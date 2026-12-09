unit PlanetarySystem.Simulation.ScenarioTests;

interface

procedure RunScenarioSerializationTests;
procedure RunScenarioValidationTests;
procedure RunScenarioJSONRejectionTests;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.NumericFormat,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Checkpoint,
  PlanetarySystem.Simulation.Persistence,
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
  ExpectedEccentricity: Double;
begin
  ExpectedEccentricity := 0.10000000000000002;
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
    Orbit.Eccentricity := 0.10000000000000002;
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

      if Restored.FindBody(Planet.Id).Orbit.Eccentricity <>
        ExpectedEccentricity then
        raise Exception.CreateFmt(
          'Scenario JSON round-trip lost Double precision. ' +
          'Expected %s, got %s. JSON: %s',
          [DoubleToStringRoundTrip(ExpectedEccentricity,
             TFormatSettings.Invariant),
           DoubleToStringRoundTrip(
             Restored.FindBody(Planet.Id).Orbit.Eccentricity,
             TFormatSettings.Invariant),
           JSONBefore]);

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

procedure TestDoubleTextRoundTrip;
var
  Value, ParsedValue: Double;
  TextValue: string;
  FS: TFormatSettings;
begin
  Value := 0.10000000000000002;
  FS := TFormatSettings.Invariant;
  TextValue := DoubleToStringRoundTrip(Value, FS);
  if not TryStrToFloat(TextValue, ParsedValue, FS) then
    raise Exception.Create('Double round-trip text could not be parsed.');
  if ParsedValue <> Value then
    raise Exception.Create('Double text formatting did not preserve all bits.');
end;

procedure TestCheckpointJSONRoundTripPreservesDoublePrecision;
var
  Scenario: TScenario;
  Checkpoint, Restored: TSimulationCheckpoint;
  FileName: string;
  ExpectedValue, ExpectedMass, ExpectedRadius: Double;
begin
  ExpectedValue := 0.10000000000000002;
  ExpectedMass := 1.0000000000000002;
  ExpectedRadius := 0.010000000000000002;
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('Precision test star', 1.0, 0.01);
    Checkpoint := TSimulationCheckpoint.Create;
    try
      Checkpoint.ScenarioJSON := Scenario.ToJSON;
      Checkpoint.TimeStepDays := ExpectedValue;
      Checkpoint.State.TimeDays := ExpectedValue;
      Checkpoint.State.SetBodyCount(1);
      Checkpoint.State.BodyInfo[0].Id := 1;
      Checkpoint.State.BodyInfo[0].Name := 'Precision test star';
      Checkpoint.State.BodyInfo[0].Kind := bkStar;
      Checkpoint.State.MassSolar[0] := ExpectedMass;
      Checkpoint.State.RadiusAU[0] := ExpectedRadius;
      Checkpoint.State.PositionXAU[0] := ExpectedValue;

      FileName := TPath.GetTempFileName;
      try
        SaveCheckpointToFile(Checkpoint, FileName);
        Restored := LoadCheckpointFromFile(FileName);
        try
          if Restored.TimeStepDays <> ExpectedValue then
            raise Exception.Create('Checkpoint time step lost Double precision.');
          if Restored.State.TimeDays <> ExpectedValue then
            raise Exception.Create('Checkpoint time lost Double precision.');
          if Restored.State.MassSolar[0] <> ExpectedMass then
            raise Exception.Create('Checkpoint mass lost Double precision.');
          if Restored.State.RadiusAU[0] <> ExpectedRadius then
            raise Exception.Create('Checkpoint radius lost Double precision.');
          if Restored.State.PositionXAU[0] <> ExpectedValue then
            raise Exception.Create('Checkpoint position lost Double precision.');
        finally
          Restored.Free;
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


function CreateValidSatelliteScenarioJSON: string;
var
  Scenario: TScenario;
  Planet, Satellite: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
begin
  Scenario := TScenario.Create;
  try
    Scenario.AddCentralStar('JSON test star', 1.0, 0.01);
    Planet := Scenario.AddBody('JSON test planet', bkPlanet,
      0.001, 0.0001);
    Satellite := Scenario.AddSatellite(Planet.Id, 'JSON test satellite',
      0.000001, 0.00001);
    Orbit := Satellite.Orbit;
    Orbit.Prograde := False;
    Satellite.Orbit := Orbit;
    Result := Scenario.ToJSON;
  finally
    Scenario.Free;
  end;
end;

function ReplaceJSONText(const AJSON, AOldText,
  ANewText: string): string;
begin
  if Pos(AOldText, AJSON) = 0 then
    raise Exception.CreateFmt('JSON test fixture does not contain "%s".',
      [AOldText]);
  Result := StringReplace(AJSON, AOldText, ANewText, [rfReplaceAll]);
end;

procedure ExpectScenarioJSONRejected(const AJSON, ATestName: string);
var
  Scenario: TScenario;
begin
  Scenario := nil;
  try
    try
      Scenario := TScenario.FromJSON(AJSON);
    except
      on E: EConvertError do
        Exit;
    end;
  finally
    Scenario.Free;
  end;
  raise Exception.Create(ATestName +
    ': malformed scenario JSON was accepted.');
end;

procedure TestJSONRejectsMissingSatelliteParent;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"ParentBodyId": "3"', '"ParentBodyId": "999"');
  ExpectScenarioJSONRejected(JSON, 'Missing satellite parent');
end;

procedure TestJSONRejectsNonPlanetSatelliteParent;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"ParentBodyId": "3"', '"ParentBodyId": "2"');
  ExpectScenarioJSONRejected(JSON, 'Satellite parent is a star');
end;

procedure TestJSONRejectsUnknownCentralStar;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"CentralStarId": "2"', '"CentralStarId": "999"');
  ExpectScenarioJSONRejected(JSON, 'Unknown central star');
end;

procedure TestJSONRejectsInvalidNextObjectId;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"NextObjectId": "5"', '"NextObjectId": "4"');
  ExpectScenarioJSONRejected(JSON, 'Next object ID is not greater than used IDs');
end;

procedure TestJSONRejectsDuplicateBodyId;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"Id": "4"', '"Id": "3"');
  ExpectScenarioJSONRejected(JSON, 'Duplicate body ID');
end;

procedure TestJSONRejectsUnsupportedVersion;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"Version": 1', '"Version": 2');
  ExpectScenarioJSONRejected(JSON, 'Unsupported scenario version');
end;

procedure TestJSONRejectsInvalidSyntax;
begin
  ExpectScenarioJSONRejected('{"Format":',
    'Invalid JSON syntax');
end;

procedure TestJSONRejectsNonObjectRoot;
begin
  ExpectScenarioJSONRejected('[]', 'Non-object JSON root');
end;

procedure TestJSONRejectsMissingRequiredField;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON, '  "Notes": "",' + sLineBreak, '');
  ExpectScenarioJSONRejected(JSON, 'Missing required Notes field');
end;

procedure TestJSONRejectsWrongVersionType;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"Version": 1', '"Version": "1"');
  ExpectScenarioJSONRejected(JSON, 'Version has string type');
end;

procedure TestJSONRejectsWrongNestedValueType;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"Prograde": true', '"Prograde": "true"');
  ExpectScenarioJSONRejected(JSON, 'Orbital Boolean has string type');
end;

procedure TestJSONRejectsMalformedLastBodyAfterEarlierBodiesLoaded;
var
  JSON: string;
begin
  JSON := CreateValidSatelliteScenarioJSON;
  JSON := ReplaceJSONText(JSON,
    '"Prograde": false', '"Prograde": "false"');
  ExpectScenarioJSONRejected(JSON,
    'Malformed orbital field in final body after earlier bodies were loaded');
end;

procedure RunJSONRejectionCase(const AName: string;
  ATest: TScenarioValidationTestProc);
begin
  Write('[RUN ] Scenario JSON rejection: ', AName, ' ... ');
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

procedure RunScenarioJSONRejectionTests;
begin
  ScenarioValidationFailures := 0;
  RunJSONRejectionCase('Missing satellite parent rejected',
    TestJSONRejectsMissingSatelliteParent);
  RunJSONRejectionCase('Satellite with star parent rejected',
    TestJSONRejectsNonPlanetSatelliteParent);
  RunJSONRejectionCase('Unknown central star rejected',
    TestJSONRejectsUnknownCentralStar);
  RunJSONRejectionCase('Invalid next object ID rejected',
    TestJSONRejectsInvalidNextObjectId);
  RunJSONRejectionCase('Duplicate body ID rejected',
    TestJSONRejectsDuplicateBodyId);
  RunJSONRejectionCase('Unsupported version rejected',
    TestJSONRejectsUnsupportedVersion);
  RunJSONRejectionCase('Invalid JSON syntax rejected',
    TestJSONRejectsInvalidSyntax);
  RunJSONRejectionCase('Non-object JSON root rejected',
    TestJSONRejectsNonObjectRoot);
  RunJSONRejectionCase('Missing required field rejected',
    TestJSONRejectsMissingRequiredField);
  RunJSONRejectionCase('Wrong version value type rejected',
    TestJSONRejectsWrongVersionType);
  RunJSONRejectionCase('Wrong nested value type rejected',
    TestJSONRejectsWrongNestedValueType);
  RunJSONRejectionCase('Late body parse failure rejected',
    TestJSONRejectsMalformedLastBodyAfterEarlierBodiesLoaded);
  if ScenarioValidationFailures > 0 then
    raise Exception.CreateFmt('%d scenario JSON rejection test(s) failed.',
      [ScenarioValidationFailures]);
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
  TestDoubleTextRoundTrip;
  TestScenarioJSONRoundTripPreservesAllData;
  TestCheckpointJSONRoundTripPreservesDoublePrecision;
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
