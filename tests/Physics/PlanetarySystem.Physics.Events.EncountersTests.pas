unit PlanetarySystem.Physics.Events.EncountersTests;

interface

procedure RunEncounterDetectionTests;

implementation

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.State,
  PlanetarySystem.Physics.Events.Encounters;

procedure Require(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if Abs(AActual - AExpected) > ATolerance then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

function CreatePairState: TSystemState;
begin
  Result := TSystemState.Create;
  Result.SetBodyCount(2);
  Result.PositionXAU[0] := 0.0;
  Result.PositionXAU[1] := 10.0;
end;

procedure TestPredictedApproachDetected;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    State.VelocityXAUPerDay[1] := -1.0;
    Encounters := TEncounterDetector.Detect(State, 0.1, 20.0);

    Require(Length(Encounters) = 1,
      'A predicted close approach must be detected.');
    Require(Encounters[0].BodyIndexA = 0,
      'Encounter body A index is incorrect.');
    Require(Encounters[0].BodyIndexB = 1,
      'Encounter body B index is incorrect.');
    CheckNear(Encounters[0].CurrentDistanceAU, 10.0, 1.0E-12,
      'Current separation is incorrect.');
    CheckNear(Encounters[0].PredictedMinimumDistanceAU, 0.0, 1.0E-12,
      'Predicted minimum separation is incorrect.');
    CheckNear(Encounters[0].TimeToClosestApproachDays, 10.0, 1.0E-12,
      'Closest-approach time is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestCurrentCloseApproachDetected;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    State.PositionXAU[1] := 0.05;
    State.VelocityXAUPerDay[1] := 1.0;
    Encounters := TEncounterDetector.Detect(State, 0.1, 20.0);

    Require(Length(Encounters) = 1,
      'A pair already inside the detection distance must be detected.');
    CheckNear(Encounters[0].TimeToClosestApproachDays, 0.0, 0.0,
      'A receding pair must use the current time as its closest approach.');
    CheckNear(Encounters[0].CurrentDistanceAU, 0.05, 1.0E-12,
      'Current close separation is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestRecedingPairNotDetected;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    State.VelocityXAUPerDay[1] := 1.0;
    Encounters := TEncounterDetector.Detect(State, 0.1, 20.0);
    Require(Length(Encounters) = 0,
      'A receding pair outside the threshold must not be detected.');
  finally
    State.Free;
  end;
end;

procedure TestHorizonLimitsPrediction;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    State.VelocityXAUPerDay[1] := -1.0;
    Encounters := TEncounterDetector.Detect(State, 0.1, 5.0);
    Require(Length(Encounters) = 0,
      'An approach beyond the prediction horizon must not be detected.');
  finally
    State.Free;
  end;
end;

procedure TestMissDistanceOutsideThreshold;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    State.PositionYAU[1] := 2.0;
    State.VelocityXAUPerDay[1] := -1.0;
    Encounters := TEncounterDetector.Detect(State, 1.0, 20.0);
    Require(Length(Encounters) = 0,
      'A predicted miss outside the threshold must not be detected.');
  finally
    State.Free;
  end;
end;

procedure TestZeroRelativeVelocity;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
begin
  State := CreatePairState;
  try
    Encounters := TEncounterDetector.Detect(State, 0.1, 20.0);
    Require(Length(Encounters) = 0,
      'A stationary distant pair must not be detected.');
  finally
    State.Free;
  end;
end;

procedure TestInvalidArgumentsRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreatePairState;
  try
    Raised := False;
    try
      TEncounterDetector.Detect(State, 0.0, 10.0);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    Require(Raised, 'A non-positive detection distance must be rejected.');

    Raised := False;
    try
      TEncounterDetector.Detect(State, 1.0, -1.0);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    Require(Raised, 'A negative prediction horizon must be rejected.');
  finally
    State.Free;
  end;
end;

procedure TestOverflowingRelativeStateRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreatePairState;
  try
    State.PositionXAU[1] := 1.0E308;
    Raised := False;
    try
      TEncounterDetector.Detect(State, 1.0, 10.0);
    except
      on E: EArgumentException do
        Raised := True;
    end;
    Require(Raised, 'An overflowing relative separation must be rejected.');
  finally
    State.Free;
  end;
end;


procedure TestMutualHillEncounterDetected;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
  ExpectedThreshold: Double;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(3);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.001;
    State.MassSolar[2] := 0.001;
    State.PositionXAU[1] := 1.0;
    State.PositionXAU[2] := 1.1;

    Encounters := TEncounterDetector.DetectMutualHillEncounters(
      State, 0, 3.0, 100.0);
    Require(Length(Encounters) = 1,
      'The close non-central pair must be detected using mutual Hill radius.');
    Require((Encounters[0].BodyIndexA = 1) and
      (Encounters[0].BodyIndexB = 2),
      'Mutual Hill detection must exclude the central body.');
    ExpectedThreshold := 3.0 * 1.05 * Power(0.002 / 3.0, 1.0 / 3.0);
    CheckNear(Encounters[0].DetectionDistanceAU, ExpectedThreshold, 1.0E-12,
      'Mutual Hill detection threshold is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestMutualHillPredictionAndValidation;
var
  State: TSystemState;
  Encounters: TArray<TEncounter>;
  Raised: Boolean;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(3);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.001;
    State.MassSolar[2] := 0.001;
    State.PositionXAU[1] := 1.0;
    State.PositionXAU[2] := 2.0;
    State.VelocityXAUPerDay[2] := -1.0;

    Encounters := TEncounterDetector.DetectMutualHillEncounters(
      State, 0, 3.0, 2.0);
    Require(Length(Encounters) = 1,
      'A predicted mutual Hill encounter must be detected.');
    CheckNear(Encounters[0].PredictedMinimumDistanceAU, 0.0, 1.0E-12,
      'Predicted mutual Hill miss distance is incorrect.');

    Raised := False;
    try
      TEncounterDetector.DetectMutualHillEncounters(State, 3, 3.0, 2.0);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    Require(Raised, 'An invalid central body index must be rejected.');

    Raised := False;
    try
      TEncounterDetector.DetectMutualHillEncounters(State, 0, 0.0, 2.0);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    Require(Raised, 'A non-positive Hill-radius multiplier must be rejected.');
  finally
    State.Free;
  end;
end;

procedure RunEncounterDetectionTests;
begin
  TestPredictedApproachDetected;
  TestCurrentCloseApproachDetected;
  TestRecedingPairNotDetected;
  TestHorizonLimitsPrediction;
  TestMissDistanceOutsideThreshold;
  TestZeroRelativeVelocity;
  TestInvalidArgumentsRejected;
  TestOverflowingRelativeStateRejected;
  TestMutualHillEncounterDetected;
  TestMutualHillPredictionAndValidation;
end;

end.
