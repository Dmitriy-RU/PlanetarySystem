unit PlanetarySystem.Physics.Orbits.Elements;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types;

type
  TOrbitRegime = (ortElliptic, ortParabolic, ortHyperbolic);

  TOrbitalElements = record
    Regime: TOrbitRegime;
    SemiMajorAxisAU: Double;
    HasSemiMajorAxis: Boolean;
    Eccentricity: Double;
    InclinationRad: Double;
    LongitudeAscendingNodeRad: Double;
    ArgumentPeriapsisRad: Double;
    PeriodDays: Double;
    HasPeriod: Boolean;
    PeriapsisDistanceAU: Double;
    ApoapsisDistanceAU: Double;
    HasApoapsis: Boolean;
  end;

  TOrbitalElementsCalculator = class sealed
  public
    // Calculates osculating elements relative to the selected central body.
    // All angular values are returned in radians.
    class function Calculate(const AState: TSystemState;
      const ACentralBodyIndex, AOrbitingBodyIndex: Integer)
      : TOrbitalElements; static;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

const
  CElementTolerance = 1.0E-12;
  CParabolicEnergyRelativeTolerance = 1.0E-12;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

procedure RequireFinite(const AValue: Double; const AMessage: string);
begin
  if not IsFiniteValue(AValue) then
    raise EArgumentException.Create(AMessage);
end;

function VectorSubtract(const A, B: TVector3D): TVector3D;
begin
  Result.X := A.X - B.X;
  Result.Y := A.Y - B.Y;
  Result.Z := A.Z - B.Z;
end;

function VectorCross(const A, B: TVector3D): TVector3D;
begin
  Result.X := A.Y * B.Z - A.Z * B.Y;
  Result.Y := A.Z * B.X - A.X * B.Z;
  Result.Z := A.X * B.Y - A.Y * B.X;
end;

function VectorDot(const A, B: TVector3D): Double;
begin
  Result := A.X * B.X + A.Y * B.Y + A.Z * B.Z;
end;

function VectorLength(const A: TVector3D): Double;
begin
  Result := Sqrt(VectorDot(A, A));
end;

function NormalizeAngle(const AAngle: Double): Double;
var
  TwoPi: Double;
begin
  TwoPi := 2.0 * Pi;
  Result := AAngle;
  while Result < 0.0 do
    Result := Result + TwoPi;
  while Result >= TwoPi do
    Result := Result - TwoPi;
end;

class function TOrbitalElementsCalculator.Calculate(
  const AState: TSystemState;
  const ACentralBodyIndex, AOrbitingBodyIndex: Integer): TOrbitalElements;
var
  CentralPosition, OrbitingPosition: TVector3D;
  CentralVelocity, OrbitingVelocity: TVector3D;
  RelativePosition, RelativeVelocity: TVector3D;
  AngularMomentum, NodeVector, EccentricityVector: TVector3D;
  Mu, RadiusSquared, Radius, SpeedSquared: Double;
  CentralMass, OrbitingMass: Double;
  AngularMomentumMagnitude, NodeMagnitude, EccentricityMagnitude: Double;
  SpecificEnergy, EnergyScale, EnergyTolerance: Double;
  CosInclination, SemiMajorAxis: Double;
  ErrorText: string;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);

  if (ACentralBodyIndex < 0) or
     (ACentralBodyIndex >= AState.BodyCount) then
    raise EArgumentOutOfRangeException.Create('ACentralBodyIndex');

  if (AOrbitingBodyIndex < 0) or
     (AOrbitingBodyIndex >= AState.BodyCount) then
    raise EArgumentOutOfRangeException.Create('AOrbitingBodyIndex');

  if ACentralBodyIndex = AOrbitingBodyIndex then
    raise EArgumentException.Create(
      'Central and orbiting body indices must be different.');

  Result := Default(TOrbitalElements);

  CentralMass := AState.MassSolar[ACentralBodyIndex];
  OrbitingMass := AState.MassSolar[AOrbitingBodyIndex];
  RequireFinite(CentralMass, 'Central body mass is not finite.');
  RequireFinite(OrbitingMass, 'Orbiting body mass is not finite.');
  if (CentralMass < 0.0) or (OrbitingMass < 0.0) then
    raise EArgumentException.Create('Selected body masses cannot be negative.');

  Mu := GravitationalConstantAU3PerSolarMassDay2 *
    (CentralMass + OrbitingMass);
  RequireFinite(Mu, 'The gravitational parameter is not finite.');
  if Mu <= 0.0 then
    raise EArgumentException.Create(
      'The combined mass of the selected bodies must be positive.');

  CentralPosition.X := AState.PositionXAU[ACentralBodyIndex];
  CentralPosition.Y := AState.PositionYAU[ACentralBodyIndex];
  CentralPosition.Z := AState.PositionZAU[ACentralBodyIndex];
  OrbitingPosition.X := AState.PositionXAU[AOrbitingBodyIndex];
  OrbitingPosition.Y := AState.PositionYAU[AOrbitingBodyIndex];
  OrbitingPosition.Z := AState.PositionZAU[AOrbitingBodyIndex];

  CentralVelocity.X := AState.VelocityXAUPerDay[ACentralBodyIndex];
  CentralVelocity.Y := AState.VelocityYAUPerDay[ACentralBodyIndex];
  CentralVelocity.Z := AState.VelocityZAUPerDay[ACentralBodyIndex];
  OrbitingVelocity.X := AState.VelocityXAUPerDay[AOrbitingBodyIndex];
  OrbitingVelocity.Y := AState.VelocityYAUPerDay[AOrbitingBodyIndex];
  OrbitingVelocity.Z := AState.VelocityZAUPerDay[AOrbitingBodyIndex];

  RelativePosition := VectorSubtract(OrbitingPosition, CentralPosition);
  RelativeVelocity := VectorSubtract(OrbitingVelocity, CentralVelocity);

  RequireFinite(RelativePosition.X, 'Relative position X is not finite.');
  RequireFinite(RelativePosition.Y, 'Relative position Y is not finite.');
  RequireFinite(RelativePosition.Z, 'Relative position Z is not finite.');
  RequireFinite(RelativeVelocity.X, 'Relative velocity X is not finite.');
  RequireFinite(RelativeVelocity.Y, 'Relative velocity Y is not finite.');
  RequireFinite(RelativeVelocity.Z, 'Relative velocity Z is not finite.');

  RadiusSquared := VectorDot(RelativePosition, RelativePosition);
  RequireFinite(RadiusSquared, 'Relative distance squared is not finite.');
  if RadiusSquared <= 0.0 then
    raise EArgumentException.Create(
      'Selected bodies must have a non-zero separation.');

  Radius := Sqrt(RadiusSquared);
  SpeedSquared := VectorDot(RelativeVelocity, RelativeVelocity);
  RequireFinite(SpeedSquared, 'Relative speed squared is not finite.');

  AngularMomentum := VectorCross(RelativePosition, RelativeVelocity);
  AngularMomentumMagnitude := VectorLength(AngularMomentum);
  RequireFinite(AngularMomentumMagnitude,
    'Specific angular momentum is not finite.');
  if AngularMomentumMagnitude <= CElementTolerance *
     Radius * Sqrt(Mu / Radius) then
    raise EArgumentException.Create(
      'Orbital elements are undefined for a radial trajectory.');

  NodeVector.X := -AngularMomentum.Y;
  NodeVector.Y := AngularMomentum.X;
  NodeVector.Z := 0.0;
  NodeMagnitude := VectorLength(NodeVector);

  EccentricityVector := VectorCross(RelativeVelocity, AngularMomentum);
  EccentricityVector.X := EccentricityVector.X / Mu -
    RelativePosition.X / Radius;
  EccentricityVector.Y := EccentricityVector.Y / Mu -
    RelativePosition.Y / Radius;
  EccentricityVector.Z := EccentricityVector.Z / Mu -
    RelativePosition.Z / Radius;
  EccentricityMagnitude := VectorLength(EccentricityVector);
  RequireFinite(EccentricityMagnitude, 'Eccentricity is not finite.');
  Result.Eccentricity := EccentricityMagnitude;

  CosInclination := AngularMomentum.Z / AngularMomentumMagnitude;
  if CosInclination > 1.0 then
    CosInclination := 1.0
  else if CosInclination < -1.0 then
    CosInclination := -1.0;
  Result.InclinationRad := ArcCos(CosInclination);
  RequireFinite(Result.InclinationRad, 'Inclination is not finite.');

  if NodeMagnitude > CElementTolerance * AngularMomentumMagnitude then
    Result.LongitudeAscendingNodeRad := NormalizeAngle(
      ArcTan2(NodeVector.Y, NodeVector.X))
  else
    Result.LongitudeAscendingNodeRad := 0.0;

  if EccentricityMagnitude > CElementTolerance then
  begin
    if NodeMagnitude > CElementTolerance * AngularMomentumMagnitude then
      Result.ArgumentPeriapsisRad := NormalizeAngle(ArcTan2(
        VectorDot(VectorCross(NodeVector, EccentricityVector),
          AngularMomentum) /
          (NodeMagnitude * EccentricityMagnitude *
           AngularMomentumMagnitude),
        VectorDot(NodeVector, EccentricityVector) /
          (NodeMagnitude * EccentricityMagnitude)))
    else
      Result.ArgumentPeriapsisRad := NormalizeAngle(
        ArcTan2(EccentricityVector.Y, EccentricityVector.X));
  end
  else
    Result.ArgumentPeriapsisRad := 0.0;

  RequireFinite(Result.LongitudeAscendingNodeRad,
    'Longitude of ascending node is not finite.');
  RequireFinite(Result.ArgumentPeriapsisRad,
    'Argument of periapsis is not finite.');

  SpecificEnergy := 0.5 * SpeedSquared - Mu / Radius;
  RequireFinite(SpecificEnergy, 'Specific orbital energy is not finite.');
  EnergyScale := 0.5 * SpeedSquared + Mu / Radius;
  RequireFinite(EnergyScale, 'Specific orbital energy scale is not finite.');
  EnergyTolerance := CParabolicEnergyRelativeTolerance * EnergyScale;

  if SpecificEnergy < -EnergyTolerance then
    Result.Regime := ortElliptic
  else if SpecificEnergy > EnergyTolerance then
    Result.Regime := ortHyperbolic
  else
    Result.Regime := ortParabolic;

  Result.PeriapsisDistanceAU :=
    Sqr(AngularMomentumMagnitude) /
    (Mu * (1.0 + EccentricityMagnitude));
  RequireFinite(Result.PeriapsisDistanceAU,
    'Periapsis distance is not finite.');

  case Result.Regime of
    ortElliptic:
      begin
        SemiMajorAxis := -Mu / (2.0 * SpecificEnergy);
        RequireFinite(SemiMajorAxis, 'Semi-major axis is not finite.');
        Result.SemiMajorAxisAU := SemiMajorAxis;
        Result.HasSemiMajorAxis := True;
        Result.PeriodDays := 2.0 * Pi *
          Sqrt(SemiMajorAxis * SemiMajorAxis * SemiMajorAxis / Mu);
        RequireFinite(Result.PeriodDays, 'Orbital period is not finite.');
        Result.HasPeriod := True;
        Result.ApoapsisDistanceAU :=
          SemiMajorAxis * (1.0 + EccentricityMagnitude);
        RequireFinite(Result.ApoapsisDistanceAU,
          'Apoapsis distance is not finite.');
        Result.HasApoapsis := True;
      end;
    ortHyperbolic:
      begin
        SemiMajorAxis := -Mu / (2.0 * SpecificEnergy);
        RequireFinite(SemiMajorAxis, 'Semi-major axis is not finite.');
        Result.SemiMajorAxisAU := SemiMajorAxis;
        Result.HasSemiMajorAxis := True;
      end;
    ortParabolic:
      begin
        Result.HasSemiMajorAxis := False;
        Result.HasPeriod := False;
        Result.HasApoapsis := False;
      end;
  end;
end;

end.
