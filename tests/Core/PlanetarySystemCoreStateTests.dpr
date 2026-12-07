program PlanetarySystemCoreStateTests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
  System.Math,
  PlanetarySystem.Core.Types in '..\..\src\Core\PlanetarySystem.Core.Types.pas',
  PlanetarySystem.Core.State in '..\..\src\Core\PlanetarySystem.Core.State.pas',
  PlanetarySystem.Simulation.Scenario in '..\..\src\Simulation\PlanetarySystem.Simulation.Scenario.pas',
  PlanetarySystem.Simulation.InitialState in '..\..\src\Simulation\PlanetarySystem.Simulation.InitialState.pas';

procedure TestSystemState;
var
  State: TSystemState;
  ErrorText: string;
begin
  State := TSystemState.Create;
  try
    if State.BodyCount <> 0 then
      raise Exception.Create('New state must be empty.');

    State.SetBodyCount(3);
    if State.BodyCount <> 3 then
      raise Exception.Create('BodyCount does not match requested count.');
    if not State.Validate(ErrorText) then
      raise Exception.Create('Valid state rejected: ' + ErrorText);

    SetLength(State.PositionXAU, 2);
    if State.Validate(ErrorText) then
      raise Exception.Create('State with mismatched array lengths was accepted.');
    if ErrorText = '' then
      raise Exception.Create('Validation failure must provide a diagnostic.');

    Writeln('PASS: system state structural validation');
  finally
    State.Free;
  end;
end;

procedure TestScenarioModel;
var
  Scenario: TScenario;
  Star, Planet, Moon, Asteroid: TScenarioBody;
  AsteroidGroup: TScenarioGroup;
  ErrorText: string;
  DuplicateStarRejected, InvalidParentRejected: Boolean;
begin
  Scenario := TScenario.Create;
  try
    if (Scenario.BodyCount <> 0) or (Scenario.GroupCount <> 1) then
      raise Exception.Create('New scenario must be empty and contain the Planets group.');
    if not Scenario.Validate(ErrorText) then
      raise Exception.Create('Empty scenario rejected: ' + ErrorText);

    Star := Scenario.AddCentralStar('Sun', 1.0, 0.00465047);
    Planet := Scenario.AddBody('Earth', bkPlanet, 3.003E-6, 4.2635E-5);
    Moon := Scenario.AddSatellite(Planet.Id, 'Moon', 3.694E-8, 1.1614E-5);
    AsteroidGroup := Scenario.AddGroup('Asteroid belt', sgAsteroidBelt);
    Asteroid := Scenario.AddBody('Ceres', bkDwarfPlanet, 4.72E-10,
      6.32E-6, AsteroidGroup.Id);

    if Scenario.CentralStarId <> Star.Id then
      raise Exception.Create('Central star ID was not retained.');
    if Planet.GroupId <> Scenario.Groups[0].Id then
      raise Exception.Create('Planet was not assigned to the built-in Planets group.');
    if (Moon.ParentBodyId <> Planet.Id) or (Moon.GroupId <> Planet.GroupId) then
      raise Exception.Create('Satellite parent/group relationship is invalid.');
    if Asteroid.GroupId <> AsteroidGroup.Id then
      raise Exception.Create('Body was not assigned to its requested group.');
    if not Scenario.Validate(ErrorText) then
      raise Exception.Create('Valid scenario rejected: ' + ErrorText);

    DuplicateStarRejected := False;
    try
      Scenario.AddCentralStar('Another star', 0.5, 0.003);
    except
      on E: EInvalidOperation do
        DuplicateStarRejected := True;
    end;
    if not DuplicateStarRejected then
      raise Exception.Create('A second central star was accepted.');

    InvalidParentRejected := False;
    try
      Scenario.AddSatellite(Star.Id, 'Invalid moon', 1.0E-9, 1.0E-6);
    except
      on E: EArgumentException do
        InvalidParentRejected := True;
    end;
    if not InvalidParentRejected then
      raise Exception.Create('A satellite of the central star was accepted.');

    Planet.MassSolar := -1.0;
    if Scenario.Validate(ErrorText) then
      raise Exception.Create('Scenario with negative body mass was accepted.');
    Planet.MassSolar := 3.003E-6;

    Writeln('PASS: logical scenario model and hierarchy validation');
  finally
    Scenario.Free;
  end;
end;


procedure TestScenarioInitialStateBuilder;
var
  Scenario: TScenario;
  Star, Planet, Moon: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
  State: TSystemState;
  ErrorText: string;
  I: Integer;
  CenterX, CenterY, CenterZ, MomentumX, MomentumY, MomentumZ: Double;
  MoonDX, MoonDY, MoonDZ: Double;
begin
  Scenario := TScenario.Create;
  try
    Star := Scenario.AddCentralStar('Sun', 1.0, 0.00465047);
    Planet := Scenario.AddBody('Earth', bkPlanet, 3.003E-6, 4.2635E-5);
    Moon := Scenario.AddSatellite(Planet.Id, 'Moon', 3.694E-8, 1.1614E-5);

    Orbit := Planet.Orbit;
    Orbit.SemiMajorAxisAU := 1.0;
    Orbit.Eccentricity := 0.0;
    Orbit.TrueAnomalyRad := 0.0;
    Planet.Orbit := Orbit;

    Orbit := Moon.Orbit;
    Orbit.SemiMajorAxisAU := 0.01;
    Orbit.Eccentricity := 0.0;
    Orbit.InclinationRad := Pi / 6.0;
    Orbit.TrueAnomalyRad := Pi / 2.0;
    Moon.Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      if State.BodyCount <> 3 then
        raise Exception.Create('Generated state has an incorrect body count.');
      if not State.Validate(ErrorText) then
        raise Exception.Create('Generated state is invalid: ' + ErrorText);
      if (State.BodyInfo[0].Id <> Star.Id) or
         (State.BodyInfo[1].Id <> Planet.Id) or
         (State.BodyInfo[2].Id <> Moon.Id) then
        raise Exception.Create('Generated body metadata was not preserved.');

      MoonDX := State.PositionXAU[2] - State.PositionXAU[1];
      MoonDY := State.PositionYAU[2] - State.PositionYAU[1];
      MoonDZ := State.PositionZAU[2] - State.PositionZAU[1];
      if Abs(Sqrt(Sqr(MoonDX) + Sqr(MoonDY) + Sqr(MoonDZ)) - 0.01) > 1.0E-10 then
        raise Exception.Create('Satellite orbital radius was not generated correctly.');
      if Abs(MoonDZ - 0.005) > 1.0E-10 then
        raise Exception.Create('Satellite inclination was not applied correctly.');

      CenterX := 0.0;
      CenterY := 0.0;
      CenterZ := 0.0;
      MomentumX := 0.0;
      MomentumY := 0.0;
      MomentumZ := 0.0;
      for I := 0 to State.BodyCount - 1 do
      begin
        CenterX := CenterX + State.MassSolar[I] * State.PositionXAU[I];
        CenterY := CenterY + State.MassSolar[I] * State.PositionYAU[I];
        CenterZ := CenterZ + State.MassSolar[I] * State.PositionZAU[I];
        MomentumX := MomentumX + State.MassSolar[I] * State.VelocityXAUPerDay[I];
        MomentumY := MomentumY + State.MassSolar[I] * State.VelocityYAUPerDay[I];
        MomentumZ := MomentumZ + State.MassSolar[I] * State.VelocityZAUPerDay[I];
      end;
      if (Abs(CenterX) > 1.0E-12) or (Abs(CenterY) > 1.0E-12) or
         (Abs(CenterZ) > 1.0E-12) then
        raise Exception.Create('Generated state is not centered on its barycenter.');
      if (Abs(MomentumX) > 1.0E-14) or (Abs(MomentumY) > 1.0E-14) or
         (Abs(MomentumZ) > 1.0E-14) then
        raise Exception.Create('Generated state has non-zero total momentum.');
    finally
      State.Free;
    end;

    Writeln('PASS: scenario-to-physical-initial-state generation');
  finally
    Scenario.Free;
  end;
end;

begin
  TestSystemState;
  TestScenarioModel;
  TestScenarioInitialStateBuilder;
  Readln;
end.
