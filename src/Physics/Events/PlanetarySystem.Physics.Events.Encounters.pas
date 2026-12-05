unit PlanetarySystem.Physics.Events.Encounters;

interface

uses
  PlanetarySystem.Core.State;

type
  TEncounter = record
    BodyIndexA: Integer;
    BodyIndexB: Integer;
    CurrentDistanceAU: Double;
    PredictedMinimumDistanceAU: Double;
    CurrentInfluenceFraction: Double;
    PredictedInfluenceFraction: Double;
    TimeToClosestApproachDays: Double;
  end;

  TEncounterDetector = class sealed
  public
    // Performs a linear relative-motion screening over the requested horizon.
    // This is a broad-phase detector, not a gravitational trajectory predictor.
    class function Detect(const AState: TSystemState;
      const ADetectionDistanceAU, AHorizonDays: Double): TArray<TEncounter>; static;
    // Evaluates pair-specific gravitational influence against the acceleration
    // background from all other bodies, including the central body.
    class function DetectAccelerationInfluenceEncounters(
      const AState: TSystemState; const ACentralBodyIndex: Integer;
      const AInfluenceThreshold, AHorizonDays: Double): TArray<TEncounter>; static;
  end;

implementation

uses
  System.Math,
  System.SysUtils,
  PlanetarySystem.Core.Types;

const
  MaxSafeAcceleration = 1.0E300;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

function AccelerationMagnitudeAt(const AState: TSystemState;
  const ATargetIndex, ASourceIndex: Integer; const ATimeDays: Double): Double;
var
  DX, DY, DZ, DistanceSquared, MassValue: Double;
begin
  DX := (AState.PositionXAU[ATargetIndex] +
    AState.VelocityXAUPerDay[ATargetIndex] * ATimeDays) -
    (AState.PositionXAU[ASourceIndex] +
    AState.VelocityXAUPerDay[ASourceIndex] * ATimeDays);
  DY := (AState.PositionYAU[ATargetIndex] +
    AState.VelocityYAUPerDay[ATargetIndex] * ATimeDays) -
    (AState.PositionYAU[ASourceIndex] +
    AState.VelocityYAUPerDay[ASourceIndex] * ATimeDays);
  DZ := (AState.PositionZAU[ATargetIndex] +
    AState.VelocityZAUPerDay[ATargetIndex] * ATimeDays) -
    (AState.PositionZAU[ASourceIndex] +
    AState.VelocityZAUPerDay[ASourceIndex] * ATimeDays);

  if not IsFiniteValue(DX) or not IsFiniteValue(DY) or
     not IsFiniteValue(DZ) then
    raise EArgumentException.Create('Predicted body separation is not finite.');

  DistanceSquared := DX * DX + DY * DY + DZ * DZ;
  if not IsFiniteValue(DistanceSquared) then
    raise EArgumentException.Create('Predicted squared separation is not finite.');

  MassValue := AState.MassSolar[ASourceIndex];
  if MassValue <= 0.0 then
    Exit(0.0);

  if DistanceSquared <= 1.0E-300 then
    Exit(MaxSafeAcceleration);

  Result := GravitationalConstantAU3PerSolarMassDay2 *
    MassValue / DistanceSquared;
  if not IsFiniteValue(Result) or (Result > MaxSafeAcceleration) then
    Result := MaxSafeAcceleration;
end;

function AddAcceleration(const ATotal, AValue: Double): Double;
begin
  if (ATotal >= MaxSafeAcceleration - AValue) or
     not IsFiniteValue(ATotal + AValue) then
    Result := MaxSafeAcceleration
  else
    Result := ATotal + AValue;
end;

function InfluenceFraction(const APairAcceleration,
  ABackgroundAcceleration: Double): Double;
var
  Ratio: Double;
begin
  if APairAcceleration <= 0.0 then
    Exit(0.0);
  if ABackgroundAcceleration <= 0.0 then
    Exit(1.0);

  if APairAcceleration >= ABackgroundAcceleration then
  begin
    Ratio := ABackgroundAcceleration / APairAcceleration;
    Result := 1.0 / (1.0 + Ratio);
  end
  else
  begin
    Ratio := APairAcceleration / ABackgroundAcceleration;
    Result := Ratio / (1.0 + Ratio);
  end;
end;

function TotalAccelerationAt(const AState: TSystemState;
  const ATargetIndex: Integer): Double;
var
  K: Integer;
  Contribution: Double;
begin
  Result := 0.0;
  for K := 0 to AState.BodyCount - 1 do
  begin
    if K = ATargetIndex then
      Continue;
    Contribution := AccelerationMagnitudeAt(
      AState, ATargetIndex, K, 0.0);
    Result := AddAcceleration(Result, Contribution);
  end;
end;

class function TEncounterDetector.Detect(const AState: TSystemState;
  const ADetectionDistanceAU, AHorizonDays: Double): TArray<TEncounter>;
var
  I, J, Count: Integer;
  RX, RY, RZ: Double;
  VX, VY, VZ: Double;
  DistanceSquared, RelativeSpeedSquared: Double;
  Projection, ClosestTime: Double;
  ClosestX, ClosestY, ClosestZ: Double;
  ClosestDistanceSquared, DetectionDistanceSquared: Double;
  ErrorText: string;
  Encounter: TEncounter;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  if not IsFiniteValue(ADetectionDistanceAU) or
     (ADetectionDistanceAU <= 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'ADetectionDistanceAU must be finite and positive.');

  if not IsFiniteValue(AHorizonDays) or (AHorizonDays < 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'AHorizonDays must be finite and non-negative.');

  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);

  DetectionDistanceSquared := ADetectionDistanceAU * ADetectionDistanceAU;
  if not IsFiniteValue(DetectionDistanceSquared) then
    raise EArgumentOutOfRangeException.Create(
      'ADetectionDistanceAU is too large.');

  Result := nil;
  Count := AState.BodyCount;

  for I := 0 to Count - 2 do
    for J := I + 1 to Count - 1 do
    begin
      RX := AState.PositionXAU[J] - AState.PositionXAU[I];
      RY := AState.PositionYAU[J] - AState.PositionYAU[I];
      RZ := AState.PositionZAU[J] - AState.PositionZAU[I];

      VX := AState.VelocityXAUPerDay[J] -
        AState.VelocityXAUPerDay[I];
      VY := AState.VelocityYAUPerDay[J] -
        AState.VelocityYAUPerDay[I];
      VZ := AState.VelocityZAUPerDay[J] -
        AState.VelocityZAUPerDay[I];

      if not IsFiniteValue(RX) or not IsFiniteValue(RY) or
         not IsFiniteValue(RZ) or not IsFiniteValue(VX) or
         not IsFiniteValue(VY) or not IsFiniteValue(VZ) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have non-finite relative state.', [I, J]);

      DistanceSquared := RX * RX + RY * RY + RZ * RZ;
      RelativeSpeedSquared := VX * VX + VY * VY + VZ * VZ;

      if not IsFiniteValue(DistanceSquared) or
         not IsFiniteValue(RelativeSpeedSquared) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid relative state.', [I, J]);

      if RelativeSpeedSquared > 0.0 then
      begin
        Projection := RX * VX + RY * VY + RZ * VZ;
        if not IsFiniteValue(Projection) then
          raise EArgumentException.CreateFmt(
            'Bodies %d and %d have an invalid relative motion.', [I, J]);

        ClosestTime := -Projection / RelativeSpeedSquared;
        if not IsFiniteValue(ClosestTime) then
          raise EArgumentException.CreateFmt(
            'Bodies %d and %d have an invalid closest-approach time.', [I, J]);

        if ClosestTime < 0.0 then
          ClosestTime := 0.0
        else if ClosestTime > AHorizonDays then
          ClosestTime := AHorizonDays;
      end
      else
        ClosestTime := 0.0;

      ClosestX := RX + VX * ClosestTime;
      ClosestY := RY + VY * ClosestTime;
      ClosestZ := RZ + VZ * ClosestTime;
      ClosestDistanceSquared :=
        ClosestX * ClosestX + ClosestY * ClosestY + ClosestZ * ClosestZ;

      if not IsFiniteValue(ClosestDistanceSquared) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid predicted separation.', [I, J]);

      if (DistanceSquared <= DetectionDistanceSquared) or
         (ClosestDistanceSquared <= DetectionDistanceSquared) then
      begin
        Encounter.BodyIndexA := I;
        Encounter.BodyIndexB := J;
        Encounter.CurrentDistanceAU := Sqrt(DistanceSquared);
        Encounter.PredictedMinimumDistanceAU := Sqrt(ClosestDistanceSquared);
        Encounter.CurrentInfluenceFraction := 0.0;
        Encounter.PredictedInfluenceFraction := 0.0;
        Encounter.TimeToClosestApproachDays := ClosestTime;

        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Encounter;
      end;
    end;
end;

class function TEncounterDetector.DetectAccelerationInfluenceEncounters(
  const AState: TSystemState; const ACentralBodyIndex: Integer;
  const AInfluenceThreshold, AHorizonDays: Double): TArray<TEncounter>;
var
  I, J: Integer;
  RX, RY, RZ, VX, VY, VZ: Double;
  DistanceSquared, RelativeSpeedSquared, Projection, ClosestTime: Double;
  ClosestX, ClosestY, ClosestZ, ClosestDistanceSquared: Double;
  PairCurrentA, PairCurrentB, PairFutureA, PairFutureB: Double;
  BackgroundCurrentA, BackgroundCurrentB: Double;
  TotalAcceleration: TArray<Double>;
  CurrentInfluence, PredictedInfluence: Double;
  ErrorText: string;
  Encounter: TEncounter;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');
  if not IsFiniteValue(AInfluenceThreshold) or
     (AInfluenceThreshold <= 0.0) or (AInfluenceThreshold >= 1.0) then
    raise EArgumentOutOfRangeException.Create(
      'AInfluenceThreshold must be between zero and one.');
  if not IsFiniteValue(AHorizonDays) or (AHorizonDays < 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'AHorizonDays must be finite and non-negative.');
  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);
  if (ACentralBodyIndex < 0) or (ACentralBodyIndex >= AState.BodyCount) then
    raise EArgumentOutOfRangeException.Create(
      'ACentralBodyIndex is outside the system body range.');
  if AState.MassSolar[ACentralBodyIndex] <= 0.0 then
    raise EArgumentException.Create('The central body must have positive mass.');

  SetLength(TotalAcceleration, AState.BodyCount);
  for I := 0 to AState.BodyCount - 1 do
    TotalAcceleration[I] := TotalAccelerationAt(AState, I);

  Result := nil;
  for I := 0 to AState.BodyCount - 2 do
  begin
    if I = ACentralBodyIndex then
      Continue;
    for J := I + 1 to AState.BodyCount - 1 do
    begin
      if J = ACentralBodyIndex then
        Continue;

      RX := AState.PositionXAU[J] - AState.PositionXAU[I];
      RY := AState.PositionYAU[J] - AState.PositionYAU[I];
      RZ := AState.PositionZAU[J] - AState.PositionZAU[I];
      VX := AState.VelocityXAUPerDay[J] - AState.VelocityXAUPerDay[I];
      VY := AState.VelocityYAUPerDay[J] - AState.VelocityYAUPerDay[I];
      VZ := AState.VelocityZAUPerDay[J] - AState.VelocityZAUPerDay[I];

      if not IsFiniteValue(RX) or not IsFiniteValue(RY) or
         not IsFiniteValue(RZ) or not IsFiniteValue(VX) or
         not IsFiniteValue(VY) or not IsFiniteValue(VZ) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have non-finite relative state.', [I, J]);

      DistanceSquared := RX * RX + RY * RY + RZ * RZ;
      RelativeSpeedSquared := VX * VX + VY * VY + VZ * VZ;
      if not IsFiniteValue(DistanceSquared) or
         not IsFiniteValue(RelativeSpeedSquared) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid relative state.', [I, J]);
      if DistanceSquared <= 0.0 then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have zero separation.', [I, J]);

      if RelativeSpeedSquared > 0.0 then
      begin
        Projection := RX * VX + RY * VY + RZ * VZ;
        if not IsFiniteValue(Projection) then
          raise EArgumentException.CreateFmt(
            'Bodies %d and %d have invalid relative motion.', [I, J]);
        ClosestTime := -Projection / RelativeSpeedSquared;
        if not IsFiniteValue(ClosestTime) then
          raise EArgumentException.CreateFmt(
            'Bodies %d and %d have invalid closest-approach time.', [I, J]);
        ClosestTime := EnsureRange(ClosestTime, 0.0, AHorizonDays);
      end
      else
        ClosestTime := 0.0;

      ClosestX := RX + VX * ClosestTime;
      ClosestY := RY + VY * ClosestTime;
      ClosestZ := RZ + VZ * ClosestTime;
      ClosestDistanceSquared :=
        Sqr(ClosestX) + Sqr(ClosestY) + Sqr(ClosestZ);
      if not IsFiniteValue(ClosestDistanceSquared) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid predicted separation.', [I, J]);

      PairCurrentA := AccelerationMagnitudeAt(AState, I, J, 0.0);
      PairCurrentB := AccelerationMagnitudeAt(AState, J, I, 0.0);
      BackgroundCurrentA := Max(0.0,
        TotalAcceleration[I] - PairCurrentA);
      BackgroundCurrentB := Max(0.0,
        TotalAcceleration[J] - PairCurrentB);
      CurrentInfluence := Max(
        InfluenceFraction(PairCurrentA, BackgroundCurrentA),
        InfluenceFraction(PairCurrentB, BackgroundCurrentB));

      PairFutureA := AccelerationMagnitudeAt(AState, I, J, ClosestTime);
      PairFutureB := AccelerationMagnitudeAt(AState, J, I, ClosestTime);
      // Keep the current background as the reference during the short
      // linear prediction. This preserves O(N^2) screening complexity.
      PredictedInfluence := Max(
        InfluenceFraction(PairFutureA, BackgroundCurrentA),
        InfluenceFraction(PairFutureB, BackgroundCurrentB));

      if (CurrentInfluence >= AInfluenceThreshold) or
         (PredictedInfluence >= AInfluenceThreshold) then
      begin
        Encounter.BodyIndexA := I;
        Encounter.BodyIndexB := J;
        Encounter.CurrentDistanceAU := Sqrt(DistanceSquared);
        Encounter.PredictedMinimumDistanceAU := Sqrt(ClosestDistanceSquared);
        Encounter.CurrentInfluenceFraction := CurrentInfluence;
        Encounter.PredictedInfluenceFraction := PredictedInfluence;
        Encounter.TimeToClosestApproachDays := ClosestTime;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Encounter;
      end;
    end;
  end;
end;

end.
