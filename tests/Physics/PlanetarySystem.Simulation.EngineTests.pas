unit PlanetarySystem.Simulation.EngineTests;

interface

procedure RunSimulationEngineTests;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  Winapi.Windows,
PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Simulation.Checkpoint,
  PlanetarySystem.Simulation.Persistence,
  PlanetarySystem.Simulation.Scenario;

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

procedure WaitForCompletedSteps(const AEngine: TSimulationEngine;
  const AMinimumSteps: UInt64);
var
  StartedAt: UInt64;
begin
  StartedAt := GetTickCount64;
  while AEngine.CompletedSteps < AMinimumSteps do
  begin
    if AEngine.Status in [ssStopped, ssFailed] then
      raise Exception.Create('Simulation stopped before reaching the expected step count.');
    if GetTickCount64 - StartedAt > 10000 then
      raise Exception.Create('Timed out waiting for integration steps.');
    Sleep(1);
  end;
end;

procedure TestRunsUntilStopped;
var
  InitialState, Snapshot: TSystemState;
  Engine: TSimulationEngine;
  Steps: UInt64;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(1);
    InitialState.VelocityXAUPerDay[0] := 2.0;

    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.TargetSimulationDaysPerSecond := 300.0;
      Engine.Start(3.0);
      WaitForCompletedSteps(Engine, 101);
      Engine.Stop;
      WaitForTerminalStatus(Engine);

      Check(Engine.Status = ssStopped,
        'Simulation must continue until explicitly stopped.');
      Steps := Engine.CompletedSteps;
      Check(Steps >= 101, 'Simulation did not perform enough integration steps.');

      Snapshot := Engine.GetSnapshot;
      try
        Check(Snapshot.TimeDays > 300.0,
          'Simulation did not advance continuously beyond a short horizon.');
        Check(Abs(Snapshot.PositionXAU[0] -
          2.0 * Snapshot.TimeDays) < 1.0E-9,
          'Simulation produced an incorrect position.');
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
      Engine.Start(1.0E-6);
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
      Engine.Start(1.0E100);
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

procedure TestEventJournalSequenceAndSnapshot;
var
  Journal: TEventJournal;
  Event: TSystemEvent;
  Events: TArray<TSystemEvent>;
begin
  Journal := TEventJournal.Create(3);
  try
    Event := Default(TSystemEvent);
    Event.Kind := sekGravitationalEncounter;
    Event.BodyNameA := 'Inner planet';
    Event.BodyNameB := 'Crossing asteroid A';

    Check(Journal.Add(Event) = 1, 'First event sequence must be one.');
    Event.TimeDays := 10.0;
    Check(Journal.Add(Event) = 2, 'Second event sequence is incorrect.');

    Events := Journal.GetSnapshot;
    Check(Length(Events) = 2, 'Journal snapshot has an incorrect length.');
    Check(Events[0].BodyNameA = 'Inner planet',
      'Event snapshot lost managed string data.');
    Events[0].BodyNameA := 'Changed outside journal';

    Events := Journal.GetSnapshot;
    Check(Events[0].BodyNameA = 'Inner planet',
      'Snapshot modification changed the journal contents.');
  finally
    Journal.Free;
  end;
end;

procedure TestEventJournalCapacityAndClear;
var
  Journal: TEventJournal;
  Event: TSystemEvent;
  Events: TArray<TSystemEvent>;
begin
  Journal := TEventJournal.Create(2);
  try
    Event := Default(TSystemEvent);
    Event.TimeDays := 1.0;
    Journal.Add(Event);
    Event.TimeDays := 2.0;
    Journal.Add(Event);
    Event.TimeDays := 3.0;
    Journal.Add(Event);

    Events := Journal.GetSnapshot;
    Check(Length(Events) = 2, 'Journal exceeded its configured capacity.');
    Check(Events[0].Sequence = 2,
      'Journal did not discard the oldest event.');
    Check(Events[1].Sequence = 3,
      'Journal did not retain the newest event.');
    Check(Abs(Events[0].TimeDays - 2.0) < 1.0E-12,
      'Journal retained an incorrect event after rollover.');

    Journal.Clear;
    Check(Journal.Count = 0, 'Clear did not empty the journal.');
    Check(Journal.Add(Event) = 4,
      'Clearing the journal must not reset its sequence counter.');
  finally
    Journal.Free;
  end;
end;

procedure TestEventJournalRejectsInvalidCapacity;
var
  Journal: TEventJournal;
  Raised: Boolean;
begin
  Raised := False;
  try
    Journal := TEventJournal.Create(0);
    Journal.Free;
  except
    on E: EArgumentOutOfRangeException do
      Raised := True;
  end;
  Check(Raised, 'A non-positive journal capacity must be rejected.');
end;


procedure TestEscapeCandidateIsJournaled;
var
  InitialState: TSystemState;
  Engine: TSimulationEngine;
  Events: TArray<TSystemEvent>;
  StartedAt: UInt64;
begin
  InitialState := TSystemState.Create;
  try
    InitialState.SetBodyCount(2);
    InitialState.BodyInfo[0].Id := 1;
    InitialState.BodyInfo[0].Name := 'Star';
    InitialState.BodyInfo[1].Id := 2;
    InitialState.BodyInfo[1].Name := 'Escaping test body';
    InitialState.MassSolar[0] := 1.0;
    InitialState.MassSolar[1] := 1.0E-10;
    InitialState.PositionXAU[1] := 1.0;
    InitialState.VelocityXAUPerDay[1] := 0.1;

    Engine := TSimulationEngine.Create(InitialState);
    try
      Engine.PauseOnEscapeCandidate := True;
      Engine.Start(0.01);
      StartedAt := GetTickCount64;
      while Engine.Status <> ssPaused do
      begin
        if Engine.Status in [ssStopped, ssFailed] then
          raise Exception.Create('Escape-candidate run stopped unexpectedly.');
        if GetTickCount64 - StartedAt > 10000 then
          raise Exception.Create('Timed out waiting for escape candidate.');
        Sleep(1);
      end;

      Events := Engine.GetEventsSnapshot;
      Check(Length(Events) = 1,
        'Expected exactly one escape-candidate event.');
      Check(Events[0].Kind = sekEscapeCandidate,
        'Unexpected event kind for hyperbolic test body.');
      Check(Events[0].BodyIdA = 2,
        'Escape event contains an incorrect body ID.');
      Check(Events[0].BodyNameA = 'Escaping test body',
        'Escape event contains an incorrect body name.');
      Check(Events[0].SpecificOrbitalEnergyAU2PerDay2 > 0.0,
        'Escape event must have positive specific orbital energy.');
      Check(Events[0].TimeDays > 0.0,
        'Escape event was not timestamped after an integration step.');
    finally
      Engine.Free;
    end;
  finally
    InitialState.Free;
  end;
end;

procedure TestCheckpointSaveInitializesEmptyEscapeFlags;
var
  Checkpoint, Loaded: TSimulationCheckpoint;
  Scenario: TScenario;
  FileName: string;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Test star', 1.0, 0.01);
    Scenario.AddBody('Test planet', bkPlanet, 0.001, 0.0001);
    Checkpoint := TSimulationCheckpoint.Create;
    try
      Checkpoint.ScenarioJSON := Scenario.ToJSON;
      Checkpoint.State.SetBodyCount(2);
      Checkpoint.State.BodyInfo[0].Id := 2;
      Checkpoint.State.BodyInfo[0].Name := 'Test star';
      Checkpoint.State.BodyInfo[0].Kind := bkStar;
      Checkpoint.State.MassSolar[0] := 1.0;
      Checkpoint.State.RadiusAU[0] := 0.01;
      Checkpoint.State.BodyInfo[1].Id := 3;
      Checkpoint.State.BodyInfo[1].Name := 'Test planet';
      Checkpoint.State.BodyInfo[1].Kind := bkPlanet;
      Checkpoint.State.MassSolar[1] := 0.001;
      Checkpoint.State.RadiusAU[1] := 0.0001;

      FileName := TPath.GetTempPath + 'PlanetarySystem-empty-escape-flags.json';
      if TFile.Exists(FileName) then
        TFile.Delete(FileName);
      try
        SaveCheckpointToFile(Checkpoint, FileName);
        Loaded := LoadCheckpointFromFile(FileName);
        try
          Check(Length(Loaded.EscapeReported) = Loaded.State.BodyCount,
            'Loading an initial checkpoint must create one escape flag per body.');
          Check(not Loaded.EscapeReported[0] and not Loaded.EscapeReported[1],
            'Initial checkpoint escape flags must all be false.');
        finally
          Loaded.Free;
        end;
      finally
        if TFile.Exists(FileName) then
          TFile.Delete(FileName);
      end;
    finally
      Checkpoint.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestCheckpointRoundTripsScenarioJSON;
var
  Checkpoint, Loaded: TSimulationCheckpoint;
  Scenario, RestoredScenario: TScenario;
  FileName: string;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Round-trip star', 1.0, 0.01);
    Scenario.AddBody('Round-trip planet', bkPlanet, 0.001, 0.0001);
    Checkpoint := TSimulationCheckpoint.Create;
    try
      Checkpoint.State.SetBodyCount(2);
      Checkpoint.State.BodyInfo[0].Id := 2;
      Checkpoint.State.BodyInfo[0].Name := 'Round-trip star';
      Checkpoint.State.BodyInfo[0].Kind := bkStar;
      Checkpoint.State.MassSolar[0] := 1.0;
      Checkpoint.State.RadiusAU[0] := 0.01;
      Checkpoint.State.BodyInfo[1].Id := 3;
      Checkpoint.State.BodyInfo[1].Name := 'Round-trip planet';
      Checkpoint.State.BodyInfo[1].Kind := bkPlanet;
      Checkpoint.State.MassSolar[1] := 0.001;
      Checkpoint.State.RadiusAU[1] := 0.0001;
      Checkpoint.ScenarioJSON := Scenario.ToJSON;
      FileName := TPath.GetTempPath + 'PlanetarySystem-scenario-checkpoint.json';
      if TFile.Exists(FileName) then
        TFile.Delete(FileName);
      try
        SaveCheckpointToFile(Checkpoint, FileName);
        Loaded := LoadCheckpointFromFile(FileName);
        try
          Check(Loaded.ScenarioJSON = Checkpoint.ScenarioJSON,
            'Checkpoint did not preserve the complete editor scenario JSON.');
          RestoredScenario := TScenario.FromJSON(Loaded.ScenarioJSON);
          try
            Check(RestoredScenario.BodyCount = 2,
              'Restored checkpoint scenario does not contain its editor bodies.');
            Check(RestoredScenario.ToJSON = Scenario.ToJSON,
              'Checkpoint scenario changed during JSON deserialization.');
          finally
            RestoredScenario.Free;
          end;
        finally
          Loaded.Free;
        end;
      finally
        if TFile.Exists(FileName) then
          TFile.Delete(FileName);
      end;
    finally
      Checkpoint.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure RunSimulationEngineTests;
begin
  TestRunsUntilStopped;
  TestInitialStateIsCopied;
  TestPauseResumeAndStop;
  TestWorkerFailureIsReported;
  TestTargetStepsPerSecond;
  TestEventJournalSequenceAndSnapshot;
  TestEventJournalCapacityAndClear;
  TestEventJournalRejectsInvalidCapacity;
  TestEscapeCandidateIsJournaled;
  TestCheckpointSaveInitializesEmptyEscapeFlags;
  TestCheckpointRoundTripsScenarioJSON;
end;

end.
