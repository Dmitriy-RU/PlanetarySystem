program PlanetarySystemCoreStateTests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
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

begin
  TestSystemState;
  TestScenarioModel;
  Readln;
end.
