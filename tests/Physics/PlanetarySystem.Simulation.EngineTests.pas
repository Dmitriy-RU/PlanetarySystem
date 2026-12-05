unit PlanetarySystem.Simulation.EngineTests;

interface

procedure RunSimulationEngineTests;

implementation

uses
  System.SysUtils,
  System.Classes,
  Winapi.Windows,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Engine;

procedure Check(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

procedure WaitForTerminalStatus(const AEngine: TSimulationEngine);
var
  StartedAt: UInt64;
begin
  StartedAt := GetTickCount64;
  while not (AEngine.Status in [ssCompleted, ssStopped, ssFailed]) do
  begin
    if GetTickCount64 - StartedAt > 10000 then
      raise Exception.Create('Timed out waiting for simulation worker.');
    Sleep(1);
  end;
end;

procedure TestRunToEndTime;
var
  InitialState, Snapshot: TSystemState;
  Engine: TSimulationEngine;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(1);
    InitialState.VelocityXAUPerDay[0] := 2.0;

    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.Start(10.0, 3.0);
      WaitForTerminalStatus(Engine);

      Check(Engine.Status = ssCompleted, 'Simulation did not complete.');
      Check(Engine.CompletedSteps = 4, 'Unexpected number of integration steps.');

      Snapshot := Engine.GetSnapshot;
      try
        Check(Abs(Snapshot.TimeDays - 10.0) < 1.0E-12,
          'Simulation did not stop at the requested end time.');
        Check(Abs(Snapshot.PositionXAU[0] - 20.0) < 1.0E-12,
          'Simulation produced an incorrect final position.');
      finally
        Snapshot.Free;
      end;
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure TestInitialStateIsCopied;
var
  InitialState, Snapshot: TSystemState;
  Engine: TSimulationEngine;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(1);
    InitialState.PositionXAU[0] := 5.0;
    Engine := TSimulationEngine.Create(InitialState);
    try
      InitialState.PositionXAU[0] := 99.0;
      Snapshot := Engine.GetSnapshot;
      try
        Check(Abs(Snapshot.PositionXAU[0] - 5.0) < 1.0E-12,
          'Engine did not keep an independent initial state.');
        Snapshot.PositionXAU[0] := -100.0;
      finally
        Snapshot.Free;
      end;

      Snapshot := Engine.GetSnapshot;
      try
        Check(Abs(Snapshot.PositionXAU[0] - 5.0) < 1.0E-12,
          'Snapshot changes leaked into the engine state.');
      finally
        Snapshot.Free;
      end;
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure TestPauseResumeAndStop;
var
  InitialState: TSystemState;
  Engine: TSimulationEngine;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(1);
    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.Start(1.0E12, 1.0E-6);
      Engine.Pause;
      Check(Engine.Status = ssPaused, 'Pause did not change engine status.');
      Engine.Resume;
      Check(Engine.Status = ssRunning, 'Resume did not restore running status.');
      Engine.Stop;
      Check(Engine.Status = ssStopped, 'Stop did not change engine status.');
      WaitForTerminalStatus(Engine);
      Check(Engine.Status = ssStopped, 'Worker did not stop cleanly.');
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure TestWorkerFailureIsReported;
var
  InitialState, Snapshot: TSystemState;
  Engine: TSimulationEngine;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(2);
    InitialState.MassSolar[0] := 1.0;
    InitialState.MassSolar[1] := 1.0;
    InitialState.PositionXAU[0] := 0.0;
    InitialState.PositionXAU[1] := 1.0;
    InitialState.VelocityXAUPerDay[1] := -1.0E200;

    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.Start(1.0E100, 1.0E100);
      WaitForTerminalStatus(Engine);
      Check(Engine.Status = ssFailed, 'Invalid integration did not fail.');
      Check(Engine.ErrorMessage <> '', 'Worker failure message is empty.');

      Snapshot := Engine.GetSnapshot;
      try
        Check(Abs(Snapshot.TimeDays) = 0.0,
          'Failed worker changed the published simulation state.');
        Check(Snapshot.PositionXAU[1] = 1.0,
          'Failed worker changed the published position.');
      finally
        Snapshot.Free;
      end;
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure TestTargetStepsPerSecond;
var
  InitialState: TSystemState;
  Engine: TSimulationEngine;
  Raised: Boolean;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(1);
    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.TargetSimulationDaysPerSecond := 60.0;
      Check(Abs(Engine.TargetSimulationDaysPerSecond - 60.0) < 1.0E-12,
        'Target step rate was not stored.');

      Raised := False;
      try
        Engine.TargetSimulationDaysPerSecond := -1.0;
      except
        on E: EArgumentOutOfRangeException do
          Raised := True;
      end;
      Check(Raised, 'Negative target step rate must be rejected.');
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure RunSimulationEngineTests;
begin
  TestRunToEndTime;
  TestInitialStateIsCopied;
  TestPauseResumeAndStop;
  TestWorkerFailureIsReported;
  TestTargetStepsPerSecond;
end;

end.
