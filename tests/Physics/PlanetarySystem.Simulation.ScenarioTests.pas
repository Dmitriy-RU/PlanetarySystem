unit PlanetarySystem.Simulation.ScenarioTests;

interface

procedure RunScenarioSerializationTests;
procedure RunScenarioValidationTests;

implementation

uses
  System.SysUtils,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Scenario;

type
  TScenarioValidationTestProc = procedure;

var
  ScenarioValidationFailures: Integer;

procedure TestScenarioJSONRoundTripPreservesAllData;
var
  Scenario, Restored: TScenario;
  Star, Planet, Satellite, Asteroid: TScenarioBody;
  Belt: TScenarioGroup;
  Orbit: TScenarioOrbitDefinition;
  JSONBefore: string;
begin
  Scenario := TScenario.Create;
  try
    Scenario.Notes := 'Scenario serialization regression test';

    Star := Scenario.AddCentralStar('Serialization star', 1.15, 0.012);

    Planet := Scenario.AddBody('Serialization planet', bkPlanet,
      0.0012, 0.00011);
    Orbit := Planet.Orbit;
    Orbit.Mode := somKeplerianElements;
    Orbit.SizeMode := osmPeriapsisAndApoapsis;
    Orbit.SemiMajorAxisAU := 1.23;
    Orbit.PeriodDays := 456.7;
    Orbit.PeriapsisAU := 0.81;
    Orbit.ApoapsisAU := 1.47;
    Orbit.Eccentricity := 0.289;
    Orbit.InclinationRad := 0.321;
    Orbit.ArgumentPeriapsisRad := 0.432;
    Orbit.TrueAnomalyRad := 0.543;
    Orbit.InitialRadiusAU := 0.654;
    Orbit.InitialSpeedAUPerDay := 0.0765;
    Orbit.DirectionAngleDeg := 67.8;
    Orbit.Prograde := True;
    Planet.Orbit := Orbit;

    Satellite := Scenario.AddSatellite(Planet.Id, 'Serialization satellite',
      0.0000013, 0.000009);
    Orbit := Satellite.Orbit;
    Orbit.Mode := somInitialVelocity;
    Orbit.SizeMode := osmApoapsis;
    Orbit.SemiMajorAxisAU := 0.034;
    Orbit.PeriodDays := 12.34;
    Orbit.PeriapsisAU := 0.012;
    Orbit.ApoapsisAU := 0.056;
    Orbit.Eccentricity := 0.17;
    Orbit.InclinationRad := 0.765;
    Orbit.ArgumentPeriapsisRad := 0.876;
    Orbit.TrueAnomalyRad := 0.987;
    Orbit.InitialRadiusAU := 0.023;
    Orbit.InitialSpeedAUPerDay := 0.0045;
    Orbit.DirectionAngleDeg := 123.4;
    Orbit.Prograde := False;
    Satellite.Orbit := Orbit;

    Belt := Scenario.AddGroup('Serialization asteroid belt',
      sgAsteroidBelt);
    Asteroid := Scenario.AddBody('Serialization asteroid', bkAsteroid,
      2.5E-12, 0.00000004, Belt.Id);
    Orbit := Asteroid.Orbit;
    Orbit.Mode := somKeplerianElements;
    Orbit.SizeMode := osmPeriod;
    Orbit.SemiMajorAxisAU := 2.1;
    Orbit.PeriodDays := 1111.25;
    Orbit.PeriapsisAU := 1.7;
    Orbit.ApoapsisAU := 2.5;
    Orbit.Eccentricity := 0.19;
    Orbit.InclinationRad := 0.112;
    Orbit.ArgumentPeriapsisRad := 1.234;
    Orbit.TrueAnomalyRad := 2.345;
    Orbit.InitialRadiusAU := 1.98;
    Orbit.InitialSpeedAUPerDay := 0.0098;
    Orbit.DirectionAngleDeg := 88.6;
    Orbit.Prograde := True;
    Asteroid.Orbit := Orbit;

    JSONBefore := Scenario.ToJSON;
    Restored := TScenario.FromJSON(JSONBefore);
    try
      if Restored.BodyCount <> Scenario.BodyCount then
        raise Exception.Create('Scenario body count changed after JSON round-trip.');
      if Restored.GroupCount <> Scenario.GroupCount then
        raise Exception.Create('Scenario group count changed after JSON round-trip.');
      if Restored.CentralStarId <> Star.Id then
        raise Exception.Create('Central star ID changed after JSON round-trip.');

      if Restored.ToJSON <> JSONBefore then
        raise Exception.Create(
          'Scenario JSON changed after serialization and deserialization. ' +
          'At least one scenario, relationship, or orbital field was not preserved.');
    finally
      Restored.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure CheckInvalidScenario(const AScenario: TScenario;
  const ATestName: string);
var
  ErrorText: string;
begin
  if AScenario.Validate(ErrorText) then
    raise Exception.Create(ATestName + ': invalid scenario was accepted.');
  if ErrorText = '' then
    raise Exception.Create(ATestName + ': validation returned no error message.');
end;

procedure TestEmptyScenarioIsValid;
var
  Scenario: TScenario;
  ErrorText: string;
begin
  Scenario := TScenario.Create;
  try
    if not Scenario.Validate(ErrorText) then
      raise Exception.Create('An empty scenario must be valid: ' + ErrorText);
  finally
    Scenario.Free;
  end;
end;

procedure TestNonEmptyScenarioRequiresCentralStar;
var
  Scenario: TScenario;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddBody('Planet without star', bkPlanet, 0.001, 0.0001);
    CheckInvalidScenario(Scenario, 'Missing central star');
  finally
    Scenario.Free;
  end;
end;

procedure TestNonPositiveMassIsRejected;
var
  Scenario: TScenario;
  Body: TScenarioBody;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Validation star', 1.0, 0.01);
    Body := Scenario.AddBody('Validation planet', bkPlanet, 0.001, 0.0001);
    Body.MassSolar := 0.0;
    CheckInvalidScenario(Scenario, 'Non-positive body mass');
  finally
    Scenario.Free;
  end;
end;

procedure TestNonPositivePhysicalRadiusIsRejected;
var
  Scenario: TScenario;
  Body: TScenarioBody;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Validation star', 1.0, 0.01);
    Body := Scenario.AddBody('Validation planet', bkPlanet, 0.001, 0.0001);
    Body.PhysicalRadiusAU := -0.0001;
    CheckInvalidScenario(Scenario, 'Non-positive physical radius');
  finally
    Scenario.Free;
  end;
end;

procedure TestUnknownGroupReferenceIsRejected;
var
  Scenario: TScenario;
  Body: TScenarioBody;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Validation star', 1.0, 0.01);
    Body := Scenario.AddBody('Validation asteroid', bkAsteroid,
      1.0E-12, 0.00000001);
    Body.GroupId := TScenarioObjectId(High(UInt64));
    CheckInvalidScenario(Scenario, 'Unknown group reference');
  finally
    Scenario.Free;
  end;
end;

procedure TestInvalidKeplerianEccentricityIsRejected;
var
  Scenario: TScenario;
  Body: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Validation star', 1.0, 0.01);
    Body := Scenario.AddBody('Validation planet', bkPlanet, 0.001, 0.0001);
    Orbit := Body.Orbit;
    Orbit.Eccentricity := -0.1;
    Body.Orbit := Orbit;
    CheckInvalidScenario(Scenario, 'Negative orbital eccentricity');
  finally
    Scenario.Free;
  end;
end;

procedure TestInvalidInitialVelocityDirectionIsRejected;
var
  Scenario: TScenario;
  Body: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Validation star', 1.0, 0.01);
    Body := Scenario.AddBody('Validation planet', bkPlanet, 0.001, 0.0001);
    Orbit := Body.Orbit;
    Orbit.Mode := somInitialVelocity;
    Orbit.InitialRadiusAU := 1.0;
    Orbit.InitialSpeedAUPerDay := 0.02;
    Orbit.DirectionAngleDeg := 181.0;
    Body.Orbit := Orbit;
    CheckInvalidScenario(Scenario, 'Initial velocity direction outside range');
  finally
    Scenario.Free;
  end;
end;

procedure TestDuplicateBodyNamesAreRejected;
var
  Scenario: TScenario;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Duplicate name', 1.0, 0.01);
    Scenario.AddBody('Duplicate name', bkPlanet, 0.001, 0.0001);
    CheckInvalidScenario(Scenario, 'Duplicate body names');
  finally
    Scenario.Free;
  end;
end;

procedure RunValidationCase(const AName: string;
  ATest: TScenarioValidationTestProc);
begin
  Write('[RUN ] Scenario validation: ', AName, ' ... ');
  try
    ATest;
    Writeln('PASS');
  except
    on E: Exception do
    begin
      Writeln('FAIL');
      Writeln('       ', E.ClassName, ': ', E.Message);
      Inc(ScenarioValidationFailures);
    end;
  end;
end;

procedure RunScenarioSerializationTests;
begin
  TestScenarioJSONRoundTripPreservesAllData;
end;

procedure RunScenarioValidationTests;
begin
  ScenarioValidationFailures := 0;
  RunValidationCase('Empty scenario accepted', TestEmptyScenarioIsValid);
  RunValidationCase('Non-empty scenario requires central star',
    TestNonEmptyScenarioRequiresCentralStar);
  RunValidationCase('Non-positive mass rejected', TestNonPositiveMassIsRejected);
  RunValidationCase('Non-positive physical radius rejected',
    TestNonPositivePhysicalRadiusIsRejected);
  RunValidationCase('Unknown group reference rejected',
    TestUnknownGroupReferenceIsRejected);
  RunValidationCase('Invalid Keplerian eccentricity rejected',
    TestInvalidKeplerianEccentricityIsRejected);
  RunValidationCase('Invalid initial-velocity direction rejected',
    TestInvalidInitialVelocityDirectionIsRejected);
  RunValidationCase('Duplicate body names rejected',
    TestDuplicateBodyNamesAreRejected);
  if ScenarioValidationFailures > 0 then
    raise Exception.CreateFmt('%d scenario validation test(s) failed.',
      [ScenarioValidationFailures]);
end;

end.
