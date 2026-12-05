unit PlanetarySystem.Simulation.Engine;

interface

uses
  System.SyncObjs,
  System.SysUtils,
  System.Classes,
  PlanetarySystem.Core.State;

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
  FTimePeriodRequested: Boolean;
    procedure ExecuteWorker;
    function GetStatus: TSimulationStatus;
    function GetCompletedSteps: UInt64;
    function GetErrorMessage: string;
    function GetTargetSimulationDaysPerSecond: Double;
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
    function GetSnapshot: TSystemState;

    property Status: TSimulationStatus read GetStatus;
    property CompletedSteps: UInt64 read GetCompletedSteps;
    property ErrorMessage: string read GetErrorMessage;
    // Zero means unlimited speed. A positive value sets simulated days per real second.
    property TargetSimulationDaysPerSecond: Double read GetTargetSimulationDaysPerSecond
      write SetTargetSimulationDaysPerSecond;
  end;

implementation

uses
  System.Math,
  System.Diagnostics,
  Winapi.MMSystem,
  PlanetarySystem.Physics.Integrators.Leapfrog;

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
  FTimePeriodRequested := timeBeginPeriod(1) = TIMERR_NOERROR;
  try
    FState := CloneState(AInitialState);
    FStatus := ssIdle;
  except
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
    FCompletedSteps := 0;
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
    if APreviousRate = 0.0 then
      ANextDeadlineTicks := AStepStartedAt + LStepTicks
    else
      ANextDeadlineTicks := TStopwatch.GetTimeStamp + LStepTicks;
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

procedure TSimulationEngine.ExecuteWorker;
var
  WorkingState: TSystemState;
  StepDays, RemainingDays: Double;
  MustWait, MustStop: Boolean;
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
