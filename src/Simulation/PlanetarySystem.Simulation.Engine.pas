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
    FState: TSystemState;
    FWorker: TSimulationWorker;
    FStatus: TSimulationStatus;
    FStopRequested: Boolean;
    FPaused: Boolean;
    FEndTimeDays: Double;
    FTimeStepDays: Double;
    FCompletedSteps: UInt64;
    FErrorMessage: string;
    procedure ExecuteWorker;
    function GetStatus: TSimulationStatus;
    function GetCompletedSteps: UInt64;
    function GetErrorMessage: string;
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
  end;

implementation

uses
  System.Math,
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
  try
    FState := CloneState(AInitialState);
    FStatus := ssIdle;
  except
    FWakeEvent.Free;
    FLock.Free;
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
  FWakeEvent.Free;
  FLock.Free;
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

procedure TSimulationEngine.ExecuteWorker;
var
  WorkingState: TSystemState;
  StepDays, RemainingDays: Double;
  MustWait, MustStop: Boolean;
begin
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
      FWakeEvent.WaitFor(High(Cardinal));
      FWakeEvent.ResetEvent;
      Continue;
    end;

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
  end;
end;

end.
