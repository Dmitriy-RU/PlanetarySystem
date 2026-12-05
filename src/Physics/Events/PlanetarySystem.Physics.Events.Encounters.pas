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
    DetectionDistanceAU: Double;
    TimeToClosestApproachDays: Double;
  end;

  TEncounterDetector = class sealed
  public
    // Performs a linear relative-motion screening over the requested horizon.
    // This is a broad-phase detector, not a gravitational trajectory predictor.
    class function Detect(const AState: TSystemState;
      const ADetectionDistanceAU, AHorizonDays: Double): TArray<TEncounter>; static;
    // Screens non-central body pairs against a multiple of their mutual Hill radius.
    class function DetectMutualHillEncounters(const AState: TSystemState;
      const ACentralBodyIndex: Integer; const AHillRadiusMultiplier,
      AHorizonDays: Double): TArray<TEncounter>; static;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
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
        Encounter.PredictedMinimumDistanceAU :=
          Sqrt(ClosestDistanceSquared);
        Encounter.DetectionDistanceAU := ADetectionDistanceAU;
        Encounter.TimeToClosestApproachDays := ClosestTime;

        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Encounter;
      end;
    end;
end;


class function TEncounterDetector.DetectMutualHillEncounters(
  const AState: TSystemState; const ACentralBodyIndex: Integer;
  const AHillRadiusMultiplier, AHorizonDays: Double): TArray<TEncounter>;
var
  I, J: Integer;
  CentralMass, PairMass: Double;
  DistanceA, DistanceB, MeanOrbitalDistance: Double;
  HillRadius, DetectionDistance, DetectionDistanceSquared: Double;
  RX, RY, RZ, VX, VY, VZ: Double;
  DistanceSquared, RelativeSpeedSquared, Projection, ClosestTime: Double;
  ClosestX, ClosestY, ClosestZ, ClosestDistanceSquared: Double;
  ErrorText: string;
  Encounter: TEncounter;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');
  if not IsFiniteValue(AHillRadiusMultiplier) or
     (AHillRadiusMultiplier <= 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'AHillRadiusMultiplier must be finite and positive.');
  if not IsFiniteValue(AHorizonDays) or (AHorizonDays < 0.0) then
    raise EArgumentOutOfRangeException.Create(
      'AHorizonDays must be finite and non-negative.');
  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);
  if (ACentralBodyIndex < 0) or (ACentralBodyIndex >= AState.BodyCount) then
    raise EArgumentOutOfRangeException.Create(
      'ACentralBodyIndex is outside the system body range.');

  CentralMass := AState.MassSolar[ACentralBodyIndex];
  if not IsFiniteValue(CentralMass) or (CentralMass <= 0.0) then
    raise EArgumentException.Create(
      'The central body must have a finite positive mass.');

  Result := nil;
  for I := 0 to AState.BodyCount - 2 do
  begin
    if I = ACentralBodyIndex then
      Continue;
    for J := I + 1 to AState.BodyCount - 1 do
    begin
      if J = ACentralBodyIndex then
        Continue;

      PairMass := AState.MassSolar[I] + AState.MassSolar[J];
      if not IsFiniteValue(PairMass) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid combined mass.', [I, J]);
      if PairMass <= 0.0 then
        Continue;

      DistanceA := Sqrt(
        Sqr(AState.PositionXAU[I] - AState.PositionXAU[ACentralBodyIndex]) +
        Sqr(AState.PositionYAU[I] - AState.PositionYAU[ACentralBodyIndex]) +
        Sqr(AState.PositionZAU[I] - AState.PositionZAU[ACentralBodyIndex]));
      DistanceB := Sqrt(
        Sqr(AState.PositionXAU[J] - AState.PositionXAU[ACentralBodyIndex]) +
        Sqr(AState.PositionYAU[J] - AState.PositionYAU[ACentralBodyIndex]) +
        Sqr(AState.PositionZAU[J] - AState.PositionZAU[ACentralBodyIndex]));
      MeanOrbitalDistance := 0.5 * (DistanceA + DistanceB);
      HillRadius := MeanOrbitalDistance *
        Power(PairMass / (3.0 * CentralMass), 1.0 / 3.0);
      DetectionDistance := AHillRadiusMultiplier * HillRadius;
      DetectionDistanceSquared := Sqr(DetectionDistance);
      if not IsFiniteValue(DetectionDistanceSquared) or
         (DetectionDistanceSquared <= 0.0) then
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

      if (DistanceSquared <= DetectionDistanceSquared) or
         (ClosestDistanceSquared <= DetectionDistanceSquared) then
      begin
        Encounter.BodyIndexA := I;
        Encounter.BodyIndexB := J;
        Encounter.CurrentDistanceAU := Sqrt(DistanceSquared);
        Encounter.PredictedMinimumDistanceAU := Sqrt(ClosestDistanceSquared);
        Encounter.DetectionDistanceAU := DetectionDistance;
        Encounter.TimeToClosestApproachDays := ClosestTime;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := Encounter;
      end;
    end;
  end;
end;

end.
