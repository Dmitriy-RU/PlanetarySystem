unit PlanetarySystem.Simulation.Engine;

interface

uses
  System.SyncObjs,
  System.SysUtils,
  System.Classes,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Simulation.Checkpoint,
  PlanetarySystem.Physics.Events.Encounters,
  PlanetarySystem.Simulation.Trajectories;

type
  TSimulationStatus = (
    ssIdle,
    ssRunning,
    ssPaused,
    ssCompleted,
    ssStopped,
    ssFailed
  );

  TSimulationEngine = class;

  TSimulationWorker = class(TThread)
  private
    FOwner: TSimulationEngine;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwner: TSimulationEngine);
  end;

  // Owns a private copy of the initial state. The worker updates that copy;
  // callers retrieve independent snapshots and never access live arrays.
  TSimulationEngine = class
  private
    FLock: TCriticalSection;
    FWakeEvent: TEvent;
    FPacingEvent: TEvent;
    FState: TSystemState;
    FWorker: TSimulationWorker;
    FStatus: TSimulationStatus;
    FStopRequested: Boolean;
    FPaused: Boolean;
    FEndTimeDays: Double;
    FTimeStepDays: Double;
    FCompletedSteps: UInt64;
    FErrorMessage: string;
    FTargetSimulationDaysPerSecond: Double;
    FEventJournal: TEventJournal;
    FTrajectoryHistory: TTrajectoryHistory;
    FTrajectoryHistoryDays: Double;
    FTrajectoryDistanceAU: Double;
    FAdaptiveTrajectoryRecording: Boolean;
    FPreviousEncounters: TArray<TEncounter>;
    FEscapeReported: TArray<Boolean>;
    FTimePeriodRequested: Boolean;
    FPauseOnGravitationalEncounter: Boolean;
    FPauseOnEscapeCandidate: Boolean;
    FEncounterInfluenceThreshold: Double;
    FEncounterPredictionHorizonDays: Double;
    procedure ProcessDynamicEvents(const AState: TSystemState;
      out AGravitationalEncounterAdded, AEscapeCandidateAdded: Boolean);
    procedure SetPauseOnGravitationalEncounter(const AValue: Boolean);
    procedure SetPauseOnEscapeCandidate(const AValue: Boolean);
    procedure SetEncounterInfluenceThreshold(const AValue: Double);
    procedure SetEncounterPredictionHorizonDays(const AValue: Double);
    function GetEventCount: Integer;
    procedure ExecuteWorker;
    function GetStatus: TSimulationStatus;
    function GetCompletedSteps: UInt64;
    function GetErrorMessage: string;
    function GetTargetSimulationDaysPerSecond: Double;
    function GetTrajectoryHistoryDays: Double;
    function GetTrajectoryDistanceAU: Double;
    function GetAdaptiveTrajectoryRecording: Boolean;
    procedure SetTargetSimulationDaysPerSecond(const AValue: Double);
    procedure WaitForPacing(const AStepStartedAt: Int64; const AStepDays: Double;
      var ANextDeadlineTicks: Int64; var APreviousRate: Double);
  public
    constructor Create(const AInitialState: TSystemState);
    destructor Destroy; override;

    // Runs from the current state time up to AEndTimeDays. The final step is
    // shortened when needed so the requested end time is not overshot.
    procedure Start(const AEndTimeDays, ATimeStepDays: Double);
    procedure Pause;
    procedure Resume;
    procedure Stop;

    // Returns a deep copy that is safe to inspect while the worker continues.
    function GetSnapshot: TSystemState; overload;
    function GetSnapshot(out ATrajectories: TTrajectorySnapshot): TSystemState; overload;
    function GetEventsSnapshot: TArray<TSystemEvent>;
    function GetTrajectoriesSnapshot: TTrajectorySnapshot;
    procedure SetTrajectoryHistoryDays(const AValue: Double);
    procedure SetTrajectoryDistanceAU(const AValue: Double);
    procedure SetAdaptiveTrajectoryRecording(const AValue: Boolean);
    function CreateCheckpoint: TSimulationCheckpoint;
    procedure RestoreCheckpoint(const ACheckpoint: TSimulationCheckpoint);

    property Status: TSimulationStatus read GetStatus;
    property CompletedSteps: UInt64 read GetCompletedSteps;
    property ErrorMessage: string read GetErrorMessage;
    // Zero means unlimited speed. A positive value sets simulated days per real second.
    property TargetSimulationDaysPerSecond: Double read GetTargetSimulationDaysPerSecond
      write SetTargetSimulationDaysPerSecond;
    property EventCount: Integer read GetEventCount;
    property TrajectoryHistoryDays: Double read GetTrajectoryHistoryDays
      write SetTrajectoryHistoryDays;
    property TrajectoryDistanceAU: Double read GetTrajectoryDistanceAU
      write SetTrajectoryDistanceAU;
    property AdaptiveTrajectoryRecording: Boolean
      read GetAdaptiveTrajectoryRecording write SetAdaptiveTrajectoryRecording;
    property PauseOnGravitationalEncounter: Boolean
      write SetPauseOnGravitationalEncounter;
    property PauseOnEscapeCandidate: Boolean
      write SetPauseOnEscapeCandidate;
    property EncounterInfluenceThreshold: Double
      write SetEncounterInfluenceThreshold;
    property EncounterPredictionHorizonDays: Double
      write SetEncounterPredictionHorizonDays;
  end;

implementation

uses
  System.Math,
  System.Diagnostics,
  Winapi.MMSystem,
  PlanetarySystem.Physics.Integrators.Leapfrog,
  PlanetarySystem.Core.Types;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

function CloneState(const ASource: TSystemState): TSystemState;
begin
  if ASource = nil then
    raise EArgumentNilException.Create('ASource');

  Result := TSystemState.Create;
  try
    Result.TimeDays := ASource.TimeDays;
    Result.SetBodyCount(ASource.BodyCount);
    Result.BodyInfo := Copy(ASource.BodyInfo, 0, Length(ASource.BodyInfo));
    Result.MassSolar := Copy(ASource.MassSolar, 0, Length(ASource.MassSolar));
    Result.RadiusAU := Copy(ASource.RadiusAU, 0, Length(ASource.RadiusAU));
    Result.PositionXAU := Copy(ASource.PositionXAU, 0, Length(ASource.PositionXAU));
    Result.PositionYAU := Copy(ASource.PositionYAU, 0, Length(ASource.PositionYAU));
    Result.PositionZAU := Copy(ASource.PositionZAU, 0, Length(ASource.PositionZAU));
    Result.VelocityXAUPerDay := Copy(ASource.VelocityXAUPerDay, 0, Length(ASource.VelocityXAUPerDay));
    Result.VelocityYAUPerDay := Copy(ASource.VelocityYAUPerDay, 0, Length(ASource.VelocityYAUPerDay));
    Result.VelocityZAUPerDay := Copy(ASource.VelocityZAUPerDay, 0, Length(ASource.VelocityZAUPerDay));
  except
    Result.Free;
    raise;
  end;
end;

constructor TSimulationWorker.Create(AOwner: TSimulationEngine);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwner := AOwner;
end;

procedure TSimulationWorker.Execute;
begin
  FOwner.ExecuteWorker;
end;

constructor TSimulationEngine.Create(const AInitialState: TSystemState);
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FWakeEvent := TEvent.Create(nil, True, False, '');
  FPacingEvent := TEvent.Create(nil, False, False, '');
  FTargetSimulationDaysPerSecond := 0.0;
  FEncounterInfluenceThreshold := 0.01;
  FEncounterPredictionHorizonDays := 0.0;
  FTimePeriodRequested := timeBeginPeriod(1) = TIMERR_NOERROR;
  try
    FState := CloneState(AInitialState);
    FEventJournal := TEventJournal.Create;
    FTrajectoryHistory := TTrajectoryHistory.Create;
    FTrajectoryHistoryDays := 1000.0;
    FTrajectoryDistanceAU := 0.001;
    FAdaptiveTrajectoryRecording := True;
    FTrajectoryHistory.Initialize(FState);
    FStatus := ssIdle;
  except
    FTrajectoryHistory.Free;
    FEventJournal.Free;
    FPacingEvent.Free;
    FWakeEvent.Free;
    FLock.Free;
    if FTimePeriodRequested then
      timeEndPeriod(1);
    raise;
  end;
end;

destructor TSimulationEngine.Destroy;
begin
  Stop;
  if Assigned(FWorker) then
  begin
    FWorker.WaitFor;
    FWorker.Free;
  end;
  FState.Free;
  FTrajectoryHistory.Free;
  FEventJournal.Free;
  FPacingEvent.Free;
  FWakeEvent.Free;
  FLock.Free;
  if FTimePeriodRequested then
    timeEndPeriod(1);
  inherited;
end;

procedure TSimulationEngine.Start(const AEndTimeDays, ATimeStepDays: Double);
var
  ErrorText: string;
begin
  if not IsFiniteValue(AEndTimeDays) then
    raise EArgumentOutOfRangeException.Create('AEndTimeDays must be finite.');
  if not IsFiniteValue(ATimeStepDays) or (ATimeStepDays <= 0.0) then
    raise EArgumentOutOfRangeException.Create('ATimeStepDays must be finite and positive.');

  FLock.Acquire;
  try
    if FStatus <> ssIdle then
      raise EInvalidOperation.Create('The simulation engine can only be started once.');
    if AEndTimeDays <= FState.TimeDays then
      raise EArgumentOutOfRangeException.Create(
        'AEndTimeDays must be later than the current simulation time.');
    if not FState.Validate(ErrorText) then
      raise EArgumentException.Create('Invalid initial state: ' + ErrorText);
    if not IsFiniteValue(FState.TimeDays) then
      raise EArgumentException.Create('Initial simulation time must be finite.');

    FEndTimeDays := AEndTimeDays;
    FTimeStepDays := ATimeStepDays;
    FStopRequested := False;
    FPaused := False;
    FErrorMessage := '';
    FStatus := ssRunning;
    FWorker := TSimulationWorker.Create(Self);
    FWorker.Start;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.Pause;
begin
  FLock.Acquire;
  try
    if FStatus = ssRunning then
    begin
      FPaused := True;
      FStatus := ssPaused;
      FWakeEvent.ResetEvent;
      FPacingEvent.SetEvent;
    end;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.Resume;
begin
  FLock.Acquire;
  try
    if FStatus = ssPaused then
    begin
      FPaused := False;
      FStatus := ssRunning;
      FWakeEvent.SetEvent;
      FPacingEvent.SetEvent;
    end;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.Stop;
begin
  FLock.Acquire;
  try
    if FStatus in [ssRunning, ssPaused] then
    begin
      FStopRequested := True;
      FStatus := ssStopped;
      FWakeEvent.SetEvent;
      FPacingEvent.SetEvent;
    end;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetSnapshot: TSystemState;
begin
  FLock.Acquire;
  try
    Result := CloneState(FState);
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetSnapshot(
  out ATrajectories: TTrajectorySnapshot): TSystemState;
begin
  FLock.Acquire;
  try
    Result := CloneState(FState);
    ATrajectories := FTrajectoryHistory.GetSnapshot;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetStatus: TSimulationStatus;
begin
  FLock.Acquire;
  try
    Result := FStatus;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetCompletedSteps: UInt64;
begin
  FLock.Acquire;
  try
    Result := FCompletedSteps;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetErrorMessage: string;
begin
  FLock.Acquire;
  try
    Result := FErrorMessage;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetTargetSimulationDaysPerSecond: Double;
begin
  FLock.Acquire;
  try
    Result := FTargetSimulationDaysPerSecond;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetTrajectoryHistoryDays: Double;
begin
  FLock.Acquire;
  try
    Result := FTrajectoryHistoryDays;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetTrajectoryDistanceAU: Double;
begin
  FLock.Acquire;
  try
    Result := FTrajectoryDistanceAU;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetAdaptiveTrajectoryRecording: Boolean;
begin
  FLock.Acquire;
  try
    Result := FAdaptiveTrajectoryRecording;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetAdaptiveTrajectoryRecording(
  const AValue: Boolean);
begin
  FLock.Acquire;
  try
    FAdaptiveTrajectoryRecording := AValue;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetPauseOnGravitationalEncounter(const AValue: Boolean);
begin
  FLock.Acquire;
  try
    FPauseOnGravitationalEncounter := AValue;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetPauseOnEscapeCandidate(const AValue: Boolean);
begin
  FLock.Acquire;
  try
    FPauseOnEscapeCandidate := AValue;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetEncounterInfluenceThreshold(const AValue: Double);
begin
  if not IsFiniteValue(AValue) or (AValue <= 0.0) or (AValue >= 1.0) then
    raise EArgumentOutOfRangeException.Create(
      'EncounterInfluenceThreshold must be between zero and one.');
  FLock.Acquire;
  try
    FEncounterInfluenceThreshold := AValue;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetEncounterPredictionHorizonDays(
  const AValue: Double);
begin
  if not IsFiniteValue(AValue) or (AValue < 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'EncounterPredictionHorizonDays must be finite and non-negative.');
  FLock.Acquire;
  try
    FEncounterPredictionHorizonDays := AValue;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetTargetSimulationDaysPerSecond(const AValue: Double);
begin
  if IsNan(AValue) or IsInfinite(AValue) or (AValue < 0.0) or
     ((AValue > 0.0) and (AValue < 0.001)) or (AValue > 1000000.0) then
    raise EArgumentOutOfRangeException.Create(
      'TargetSimulationDaysPerSecond must be zero or between 0.001 and 1000000.');

  FLock.Acquire;
  try
    FTargetSimulationDaysPerSecond := AValue;
    FPacingEvent.SetEvent;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.WaitForPacing(const AStepStartedAt: Int64;
  const AStepDays: Double; var ANextDeadlineTicks: Int64;
  var APreviousRate: Double);
var
  LRate: Double;
  LStepTicks, LRemainingTicks: Int64;
  LWaitMilliseconds: Integer;
  LNow: Int64;
begin
  // Keep deadlines on one cumulative timeline. Scheduling each step relative
  // to its own start would accumulate wake-up latency as simulation drift.
  FLock.Acquire;
  try
    if FStopRequested or FPaused then
    begin
      ANextDeadlineTicks := 0;
      APreviousRate := 0.0;
      Exit;
    end;
    LRate := FTargetSimulationDaysPerSecond;
  finally
    FLock.Release;
  end;

  if LRate <= 0.0 then
  begin
    ANextDeadlineTicks := 0;
    APreviousRate := 0.0;
    Exit;
  end;

  LStepTicks := Max(1, Round(TStopwatch.Frequency * AStepDays / LRate));
  if (ANextDeadlineTicks = 0) or (LRate <> APreviousRate) then
  begin
    ANextDeadlineTicks := AStepStartedAt + LStepTicks;
  end
  else
    Inc(ANextDeadlineTicks, LStepTicks);
  APreviousRate := LRate;

  while True do
  begin
    FLock.Acquire;
    try
      if FStopRequested or FPaused then
      begin
        ANextDeadlineTicks := 0;
        APreviousRate := 0.0;
        Exit;
      end;
      LRate := FTargetSimulationDaysPerSecond;
    finally
      FLock.Release;
    end;

    if LRate <= 0.0 then
    begin
      ANextDeadlineTicks := 0;
      APreviousRate := 0.0;
      Exit;
    end;

    if LRate <> APreviousRate then
    begin
      // Apply the new rate to the current step without adding an extra
      // full step interval after its computation has already finished.
      LStepTicks := Max(1, Round(TStopwatch.Frequency * AStepDays / LRate));
      ANextDeadlineTicks := AStepStartedAt + LStepTicks;
      APreviousRate := LRate;
    end;

    LNow := TStopwatch.GetTimeStamp;
    LRemainingTicks := ANextDeadlineTicks - LNow;
    if LRemainingTicks <= 0 then
      Exit;

    // timeBeginPeriod(1) is requested for this engine, so a 1 ms wait is
    // available on supported Windows systems. The cumulative deadline keeps
    // small wake-up overshoots from accumulating over the whole run.
    LWaitMilliseconds := Ceil(
      LRemainingTicks * 1000.0 / TStopwatch.Frequency);
    LWaitMilliseconds := EnsureRange(LWaitMilliseconds, 1, 100);
    FPacingEvent.WaitFor(LWaitMilliseconds);
  end;
end;


function TSimulationEngine.GetEventsSnapshot: TArray<TSystemEvent>;
begin
  Result := FEventJournal.GetSnapshot;
end;

function TSimulationEngine.CreateCheckpoint: TSimulationCheckpoint;
begin
  FLock.Acquire;
  try
    Result := TSimulationCheckpoint.Create;
    try
      Result.State.Free;
      Result.State := CloneState(FState);
      Result.Events := FEventJournal.GetSnapshot;
      Result.Trajectories := FTrajectoryHistory.GetSnapshot;
      Result.TrajectoryHistoryDays := FTrajectoryHistoryDays;
      Result.TrajectoryDistanceAU := FTrajectoryDistanceAU;
      Result.PreviousEncounters := Copy(FPreviousEncounters, 0,
        Length(FPreviousEncounters));
      Result.EscapeReported := Copy(FEscapeReported, 0,
        Length(FEscapeReported));
      Result.EndTimeDays := FEndTimeDays;
      Result.TimeStepDays := FTimeStepDays;
      Result.CompletedSteps := FCompletedSteps;
      Result.TargetSimulationDaysPerSecond := FTargetSimulationDaysPerSecond;
    except
      Result.Free;
      raise;
    end;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.RestoreCheckpoint(
  const ACheckpoint: TSimulationCheckpoint);
var
  ErrorText: string;
begin
  if ACheckpoint = nil then
    raise EArgumentNilException.Create('ACheckpoint');
  if ACheckpoint.State = nil then
    raise EArgumentException.Create('Checkpoint has no system state.');
  if not ACheckpoint.State.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid checkpoint state: ' + ErrorText);
  if not IsFiniteValue(ACheckpoint.State.TimeDays) then
    raise EArgumentException.Create('Checkpoint time must be finite.');
  if not IsFiniteValue(ACheckpoint.EndTimeDays) or
     not IsFiniteValue(ACheckpoint.TimeStepDays) or
     not IsFiniteValue(ACheckpoint.TargetSimulationDaysPerSecond) or
     not IsFiniteValue(ACheckpoint.TrajectoryHistoryDays) or
     not IsFiniteValue(ACheckpoint.TrajectoryDistanceAU) or
     (ACheckpoint.TimeStepDays <= 0.0) or
     (ACheckpoint.TargetSimulationDaysPerSecond < 0.0) or
     (ACheckpoint.TrajectoryHistoryDays < 1.0) or
     (ACheckpoint.TrajectoryHistoryDays > 10000000.0) or
     (ACheckpoint.TrajectoryDistanceAU <= 0.0) or
     (ACheckpoint.TrajectoryDistanceAU > 1000.0) then
    raise EArgumentException.Create('Checkpoint contains invalid run settings.');
  if (Length(ACheckpoint.EscapeReported) <> 0) and
     (Length(ACheckpoint.EscapeReported) <> ACheckpoint.State.BodyCount) then
    raise EArgumentException.Create('Checkpoint escape flags do not match body count.');

  FLock.Acquire;
  try
    if (FStatus <> ssIdle) or Assigned(FWorker) then
      raise EInvalidOperation.Create(
        'A checkpoint can only be restored before the engine is started.');
    FState.Free;
    FState := CloneState(ACheckpoint.State);
    FEventJournal.RestoreSnapshot(ACheckpoint.Events);
    FTrajectoryHistoryDays := ACheckpoint.TrajectoryHistoryDays;
    FTrajectoryDistanceAU := ACheckpoint.TrajectoryDistanceAU;
    FTrajectoryHistory.RestoreSnapshot(ACheckpoint.Trajectories, FState);
    FPreviousEncounters := Copy(ACheckpoint.PreviousEncounters, 0,
      Length(ACheckpoint.PreviousEncounters));
    FEscapeReported := Copy(ACheckpoint.EscapeReported, 0,
      Length(ACheckpoint.EscapeReported));
    if Length(FEscapeReported) = 0 then
      SetLength(FEscapeReported, FState.BodyCount);
    FEndTimeDays := ACheckpoint.EndTimeDays;
    FTimeStepDays := ACheckpoint.TimeStepDays;
    FCompletedSteps := ACheckpoint.CompletedSteps;
    FTargetSimulationDaysPerSecond :=
      ACheckpoint.TargetSimulationDaysPerSecond;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetTrajectoriesSnapshot: TTrajectorySnapshot;
begin
  FLock.Acquire;
  try
    Result := FTrajectoryHistory.GetSnapshot;
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetTrajectoryHistoryDays(const AValue: Double);
begin
  if IsNan(AValue) or IsInfinite(AValue) or (AValue < 1.0) or (AValue > 10000000.0) then
    raise EArgumentOutOfRangeException.Create('TrajectoryHistoryDays must be between 1 and 10000000.');
  FLock.Acquire;
  try
    FTrajectoryHistoryDays := AValue;
    
  finally
    FLock.Release;
  end;
end;

procedure TSimulationEngine.SetTrajectoryDistanceAU(const AValue: Double);
begin
  if IsNan(AValue) or IsInfinite(AValue) or (AValue <= 0.0) or (AValue > 1000.0) then
    raise EArgumentOutOfRangeException.Create('TrajectoryDistanceAU must be positive and no greater than 1000.');
  FLock.Acquire;
  try
    FTrajectoryDistanceAU := AValue;
  finally
    FLock.Release;
  end;
end;

function TSimulationEngine.GetEventCount: Integer;
begin
  Result := FEventJournal.Count;
end;

procedure TSimulationEngine.ProcessDynamicEvents(const AState: TSystemState;
  out AGravitationalEncounterAdded, AEscapeCandidateAdded: Boolean);
var
  CentralIndex, I, J: Integer;
  Encounters: TArray<TEncounter>;
  CurrentEncounter: TEncounter;
  Event: TSystemEvent;
  RX, RY, RZ, VX, VY, VZ: Double;
  DistanceSquared, SpeedSquared, RadialVelocity: Double;
  SpecificEnergy, CentralMass, BodyMass: Double;
  IsNewEncounter: Boolean;
begin
  AGravitationalEncounterAdded := False;
  AEscapeCandidateAdded := False;
  if AState.BodyCount < 2 then
  begin
    FPreviousEncounters := nil;
    SetLength(FEscapeReported, AState.BodyCount);
    Exit;
  end;

  CentralIndex := 0;
  for I := 1 to AState.BodyCount - 1 do
    if AState.MassSolar[I] > AState.MassSolar[CentralIndex] then
      CentralIndex := I;

  // Inspect the committed physical-step candidate, not a UI timer snapshot.
  try
    Encounters := TEncounterDetector.DetectAccelerationInfluenceEncounters(
      AState, CentralIndex, FEncounterInfluenceThreshold,
      FEncounterPredictionHorizonDays);
  except
    // Event diagnostics must never terminate a valid physical integration.
    Encounters := nil;
  end;

  for I := 0 to High(Encounters) do
  begin
    CurrentEncounter := Encounters[I];
    IsNewEncounter := True;
    for J := 0 to High(FPreviousEncounters) do
      if (FPreviousEncounters[J].BodyIndexA = CurrentEncounter.BodyIndexA) and
         (FPreviousEncounters[J].BodyIndexB = CurrentEncounter.BodyIndexB) then
      begin
        IsNewEncounter := False;
        Break;
      end;

    if IsNewEncounter then
    begin
      RX := AState.PositionXAU[CurrentEncounter.BodyIndexB] -
        AState.PositionXAU[CurrentEncounter.BodyIndexA];
      RY := AState.PositionYAU[CurrentEncounter.BodyIndexB] -
        AState.PositionYAU[CurrentEncounter.BodyIndexA];
      RZ := AState.PositionZAU[CurrentEncounter.BodyIndexB] -
        AState.PositionZAU[CurrentEncounter.BodyIndexA];
      VX := AState.VelocityXAUPerDay[CurrentEncounter.BodyIndexB] -
        AState.VelocityXAUPerDay[CurrentEncounter.BodyIndexA];
      VY := AState.VelocityYAUPerDay[CurrentEncounter.BodyIndexB] -
        AState.VelocityYAUPerDay[CurrentEncounter.BodyIndexA];
      VZ := AState.VelocityZAUPerDay[CurrentEncounter.BodyIndexB] -
        AState.VelocityZAUPerDay[CurrentEncounter.BodyIndexA];

      Event := Default(TSystemEvent);
      Event.Kind := sekGravitationalEncounter;
      Event.TimeDays := AState.TimeDays;
      Event.BodyIdA := AState.BodyInfo[CurrentEncounter.BodyIndexA].Id;
      Event.BodyIdB := AState.BodyInfo[CurrentEncounter.BodyIndexB].Id;
      Event.BodyNameA := AState.BodyInfo[CurrentEncounter.BodyIndexA].Name;
      Event.BodyNameB := AState.BodyInfo[CurrentEncounter.BodyIndexB].Name;
      Event.DistanceAU := Sqrt(Sqr(RX) + Sqr(RY) + Sqr(RZ));
      Event.RelativeSpeedAUPerDay := Sqrt(Sqr(VX) + Sqr(VY) + Sqr(VZ));
      Event.InfluenceFraction := CurrentEncounter.CurrentInfluenceFraction;
      FEventJournal.Add(Event);
      AGravitationalEncounterAdded := True;
    end;
  end;
  FPreviousEncounters := Copy(Encounters, 0, Length(Encounters));

  if Length(FEscapeReported) <> AState.BodyCount then
    SetLength(FEscapeReported, AState.BodyCount);

  CentralMass := AState.MassSolar[CentralIndex];
  for I := 0 to AState.BodyCount - 1 do
  begin
    if (I = CentralIndex) or FEscapeReported[I] then
      Continue;

    RX := AState.PositionXAU[I] - AState.PositionXAU[CentralIndex];
    RY := AState.PositionYAU[I] - AState.PositionYAU[CentralIndex];
    RZ := AState.PositionZAU[I] - AState.PositionZAU[CentralIndex];
    VX := AState.VelocityXAUPerDay[I] -
      AState.VelocityXAUPerDay[CentralIndex];
    VY := AState.VelocityYAUPerDay[I] -
      AState.VelocityYAUPerDay[CentralIndex];
    VZ := AState.VelocityZAUPerDay[I] -
      AState.VelocityZAUPerDay[CentralIndex];

    DistanceSquared := Sqr(RX) + Sqr(RY) + Sqr(RZ);
    SpeedSquared := Sqr(VX) + Sqr(VY) + Sqr(VZ);
    if DistanceSquared <= 0.0 then
      Continue;

    RadialVelocity := RX * VX + RY * VY + RZ * VZ;
    BodyMass := AState.MassSolar[I];
    SpecificEnergy := 0.5 * SpeedSquared -
      GravitationalConstantAU3PerSolarMassDay2 *
      (CentralMass + BodyMass) / Sqrt(DistanceSquared);

    // Candidate only: positive two-body energy and outward motion are required.
    if (SpecificEnergy > 0.0) and (RadialVelocity > 0.0) then
    begin
      Event := Default(TSystemEvent);
      Event.Kind := sekEscapeCandidate;
      Event.TimeDays := AState.TimeDays;
      Event.BodyIdA := AState.BodyInfo[I].Id;
      Event.BodyNameA := AState.BodyInfo[I].Name;
      Event.BodyIdB := AState.BodyInfo[CentralIndex].Id;
      Event.BodyNameB := AState.BodyInfo[CentralIndex].Name;
      Event.DistanceAU := Sqrt(DistanceSquared);
      Event.RelativeSpeedAUPerDay := Sqrt(SpeedSquared);
      Event.SpecificOrbitalEnergyAU2PerDay2 := SpecificEnergy;
      FEventJournal.Add(Event);
      AEscapeCandidateAdded := True;
      FEscapeReported[I] := True;
    end;
  end;
end;

procedure TSimulationEngine.ExecuteWorker;
var
  WorkingState: TSystemState;
  StepDays, RemainingDays: Double;
  MustWait, MustStop: Boolean;
  GravitationalEncounterAdded, EscapeCandidateAdded: Boolean;
  StepStartedAt: Int64;
  NextPacingDeadlineTicks: Int64;
  PreviousPacingRate: Double;
begin
  NextPacingDeadlineTicks := 0;
  PreviousPacingRate := 0.0;
  while True do
  begin
    WorkingState := nil;
    MustWait := False;
    MustStop := False;

    FLock.Acquire;
    try
      MustStop := FStopRequested;
      if not MustStop then
      begin
        MustWait := FPaused;
        if not MustWait then
        begin
          RemainingDays := FEndTimeDays - FState.TimeDays;
          if RemainingDays <= 0.0 then
          begin
            FStatus := ssCompleted;
            MustStop := True;
          end
          else
          begin
            StepDays := Min(FTimeStepDays, RemainingDays);
            WorkingState := CloneState(FState);
          end;
        end;
      end;
    finally
      FLock.Release;
    end;

    if MustStop then
      Break;

    if MustWait then
    begin
      NextPacingDeadlineTicks := 0;
      PreviousPacingRate := 0.0;
      FWakeEvent.WaitFor(High(Cardinal));
      FWakeEvent.ResetEvent;
      Continue;
    end;

    StepStartedAt := TStopwatch.GetTimeStamp;
    try
      TLeapfrogIntegrator.Step(WorkingState, StepDays);
    except
      on E: Exception do
      begin
        WorkingState.Free;
        WorkingState := nil;
        FLock.Acquire;
        try
          if not FStopRequested then
          begin
            FErrorMessage := E.ClassName + ': ' + E.Message;
            FStatus := ssFailed;
          end;
        finally
          FLock.Release;
        end;
        Break;
      end;
    end;

    FLock.Acquire;
    try
      if FStopRequested then
      begin
        WorkingState.Free;
        WorkingState := nil;
        Break;
      end;

      ProcessDynamicEvents(WorkingState, GravitationalEncounterAdded,
        EscapeCandidateAdded);
      FTrajectoryHistory.AddState(WorkingState, FTrajectoryDistanceAU,
        FAdaptiveTrajectoryRecording);
      if (GravitationalEncounterAdded and FPauseOnGravitationalEncounter) or
         (EscapeCandidateAdded and FPauseOnEscapeCandidate) then
      begin
        FPaused := True;
        FStatus := ssPaused;
      end;
      FState.Free;
      FState := WorkingState;
      WorkingState := nil;
      Inc(FCompletedSteps);
    finally
      FLock.Release;
    end;

    WaitForPacing(StepStartedAt, StepDays,
      NextPacingDeadlineTicks, PreviousPacingRate);
  end;
end;

end.
