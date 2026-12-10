program PlanetarySystemDirectGravityTests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types in '..\..\src\Core\PlanetarySystem.Core.Types.pas',
  PlanetarySystem.Core.NumericFormat in '..\..\src\Core\PlanetarySystem.Core.NumericFormat.pas',
  PlanetarySystem.Core.State in '..\..\src\Core\PlanetarySystem.Core.State.pas',
  PlanetarySystem.Physics.Gravity.Direct in '..\..\src\Physics\Gravity\PlanetarySystem.Physics.Gravity.Direct.pas',
  PlanetarySystem.Physics.Events.Encounters in '..\..\src\Physics\Events\PlanetarySystem.Physics.Events.Encounters.pas',
  PlanetarySystem.Physics.Events.EncountersTests in 'PlanetarySystem.Physics.Events.EncountersTests.pas',
  PlanetarySystem.Physics.Integrators.Leapfrog in '..\..\src\Physics\Integrators\PlanetarySystem.Physics.Integrators.Leapfrog.pas',
  PlanetarySystem.Physics.Integrators.LeapfrogTests in 'PlanetarySystem.Physics.Integrators.LeapfrogTests.pas',
  PlanetarySystem.Physics.Diagnostics.System in '..\..\src\Physics\Diagnostics\PlanetarySystem.Physics.Diagnostics.System.pas',
  PlanetarySystem.Physics.Diagnostics.Tests in 'PlanetarySystem.Physics.Diagnostics.Tests.pas',
  PlanetarySystem.Physics.Orbits.Elements in '..\..\src\Physics\Orbits\PlanetarySystem.Physics.Orbits.Elements.pas',
  PlanetarySystem.Physics.Orbits.ElementsTests in 'PlanetarySystem.Physics.Orbits.ElementsTests.pas',
  PlanetarySystem.Physics.ThreeBodyTests in 'PlanetarySystem.Physics.ThreeBodyTests.pas',
  PlanetarySystem.Simulation.EngineTests in 'PlanetarySystem.Simulation.EngineTests.pas',
  PlanetarySystem.Simulation.InitialStateTests in 'PlanetarySystem.Simulation.InitialStateTests.pas',
  PlanetarySystem.Simulation.ScenarioTests in 'PlanetarySystem.Simulation.ScenarioTests.pas',
  PlanetarySystem.Simulation.CatalogTests in 'PlanetarySystem.Simulation.CatalogTests.pas',
  PlanetarySystem.Simulation.Checkpoint in '..\..\src\Simulation\PlanetarySystem.Simulation.Checkpoint.pas',
  PlanetarySystem.Simulation.Engine in '..\..\src\Simulation\PlanetarySystem.Simulation.Engine.pas',
  PlanetarySystem.Simulation.Events in '..\..\src\Simulation\PlanetarySystem.Simulation.Events.pas',
  PlanetarySystem.Simulation.Persistence in '..\..\src\Simulation\PlanetarySystem.Simulation.Persistence.pas',
  PlanetarySystem.Simulation.Scenario in '..\..\src\Simulation\PlanetarySystem.Simulation.Scenario.pas',
  PlanetarySystem.Simulation.InitialState in '..\..\src\Simulation\PlanetarySystem.Simulation.InitialState.pas',
  PlanetarySystem.Simulation.Trajectories in '..\..\src\Simulation\PlanetarySystem.Simulation.Trajectories.pas';

type
  TTestProc = procedure;

var
  PassedCount: Integer = 0;
  FailedCount: Integer = 0;

procedure RunTest(const AName: string; ATest: TTestProc);
begin
  Write('[RUN ] ', AName, ' ... ');
  try
    ATest;
    Inc(PassedCount);
    Writeln('PASS');
  except
    on E: Exception do
    begin
      Inc(FailedCount);
      Writeln('FAIL');
      Writeln('       ', E.ClassName, ': ', E.Message);
    end;
  end;
end;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if Abs(AActual - AExpected) > ATolerance then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

procedure TestTwoBodyAcceleration;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
  G: Double;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.001;
    State.PositionXAU[0] := 0.0;
    State.PositionXAU[1] := 1.0;

    TDirectGravity.CalculateAccelerations(State, Acceleration);
    G := GravitationalConstantAU3PerSolarMassDay2;

    CheckNear(Acceleration[0].X, G * 0.001, 1.0E-15,
      'Primary acceleration is incorrect.');
    CheckNear(Acceleration[1].X, -G, 1.0E-15,
      'Secondary acceleration is incorrect.');
    CheckNear(Acceleration[0].Y, 0.0, 1.0E-15,
      'Unexpected Y acceleration.');
    CheckNear(Acceleration[0].Z, 0.0, 1.0E-15,
      'Unexpected Z acceleration.');
  finally
    State.Free;
  end;
end;

procedure TestMomentumBalance;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
  TotalX, TotalY, TotalZ: Double;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(3);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.2;
    State.MassSolar[2] := 0.003;

    State.PositionXAU[0] := -1.0;
    State.PositionYAU[0] := 0.2;
    State.PositionXAU[1] := 0.5;
    State.PositionYAU[1] := -0.3;
    State.PositionXAU[2] := 0.1;
    State.PositionYAU[2] := 1.2;

    TDirectGravity.CalculateAccelerations(State, Acceleration);

    TotalX := 0.0;
    TotalY := 0.0;
    TotalZ := 0.0;
    for var I := 0 to State.BodyCount - 1 do
    begin
      TotalX := TotalX + State.MassSolar[I] * Acceleration[I].X;
      TotalY := TotalY + State.MassSolar[I] * Acceleration[I].Y;
      TotalZ := TotalZ + State.MassSolar[I] * Acceleration[I].Z;
    end;

    CheckNear(TotalX, 0.0, 1.0E-15, 'Total X force is not balanced.');
    CheckNear(TotalY, 0.0, 1.0E-15, 'Total Y force is not balanced.');
    CheckNear(TotalZ, 0.0, 1.0E-15, 'Total Z force is not balanced.');
  finally
    State.Free;
  end;
end;

procedure TestSymmetricConfiguration;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(3);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 1.0;
    State.MassSolar[2] := 1.0;
    State.PositionXAU[0] := -1.0;
    State.PositionXAU[1] := 1.0;
    State.PositionXAU[2] := 0.0;

    TDirectGravity.CalculateAccelerations(State, Acceleration);

    CheckNear(Acceleration[2].X, 0.0, 1.0E-15,
      'Symmetric central body must have zero X acceleration.');
    CheckNear(Acceleration[2].Y, 0.0, 1.0E-15,
      'Symmetric central body must have zero Y acceleration.');
    CheckNear(Acceleration[2].Z, 0.0, 1.0E-15,
      'Symmetric central body must have zero Z acceleration.');
  finally
    State.Free;
  end;
end;

procedure TestSingleBodyAndReusableBuffer;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(1);
    State.MassSolar[0] := 1.0;
    SetLength(Acceleration, 4);

    TDirectGravity.CalculateAccelerations(State, Acceleration);

    if Length(Acceleration) <> 1 then
      raise Exception.Create('Acceleration buffer was not resized.');

    CheckNear(Acceleration[0].X, 0.0, 0.0,
      'Single body must have zero acceleration.');
  finally
    State.Free;
  end;
end;

procedure TestCoincidentBodiesRejected;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
  Raised: Boolean;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 1.0;
    Raised := False;
    try
      TDirectGravity.CalculateAccelerations(State, Acceleration);
    except
      on E: EArgumentException do
        Raised := True;
    end;

    if not Raised then
      raise Exception.Create('Coincident bodies must be rejected.');
  finally
    State.Free;
  end;
end;

procedure TestNegativeMassRejected;
var
  State: TSystemState;
  Acceleration: TArray<TVector3D>;
  Raised: Boolean;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(1);
    State.MassSolar[0] := -1.0;
    Raised := False;
    try
      TDirectGravity.CalculateAccelerations(State, Acceleration);
    except
      on E: EArgumentException do
        Raised := True;
    end;

    if not Raised then
      raise Exception.Create('Negative mass must be rejected.');
  finally
    State.Free;
  end;
end;

begin
  Writeln('PlanetarySystem Direct Gravity Tests');
  Writeln('====================================');
  Writeln;

  RunTest('Two-body acceleration', TestTwoBodyAcceleration);
  RunTest('Momentum balance', TestMomentumBalance);
  RunTest('Symmetric configuration', TestSymmetricConfiguration);
  RunTest('Single body and reusable buffer', TestSingleBodyAndReusableBuffer);
  RunTest('Coincident bodies rejected', TestCoincidentBodiesRejected);
  RunTest('Negative mass rejected', TestNegativeMassRejected);
  RunTest('Leapfrog integrator', RunLeapfrogTests);
  RunTest('System diagnostics', RunSystemDiagnosticsTests);
  RunTest('Orbital elements', RunOrbitalElementsTests);
  RunTest('Three-body dynamics', RunThreeBodyPerturbationTests);
  RunTest('Simulation engine', RunSimulationEngineTests);
  RunTest('Scenario initial-state builder', RunInitialStateBuilderTests);
  RunTest('Scenario JSON serialization', RunScenarioSerializationTests);
  RunTest('Scenario validation', RunScenarioValidationTests);
  RunTest('Scenario JSON rejection', RunScenarioJSONRejectionTests);
  RunTest('Built-in body catalog', RunBodyCatalogTests);
  RunTest('Encounter detection', RunEncounterDetectionTests);

  Writeln;
  Writeln('====================================');
  Writeln(Format('Results: %d passed, %d failed, %d total',
    [PassedCount, FailedCount, PassedCount + FailedCount]));

  if FailedCount = 0 then
    Writeln('ALL TESTS PASSED')
  else
  begin
    Writeln('TESTS FAILED');
    ExitCode := 1;
  end;

  Readln;
end.
