unit PlanetarySystem.Physics.Orbits.ElementsTests;

interface

procedure RunOrbitalElementsTests;

implementation

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Physics.Orbits.Elements;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if IsNan(AActual) or IsInfinite(AActual) or
     (Abs(AActual - AExpected) > ATolerance) then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

procedure CheckTrue(const AValue: Boolean; const AMessage: string);
begin
  if not AValue then
    raise Exception.Create(AMessage);
end;

function CreateTwoBodyState(const AMassCentral, AMassOrbiting: Double)
  : TSystemState;
begin
  Result := TSystemState.Create;
  Result.SetBodyCount(2);
  Result.MassSolar[0] := AMassCentral;
  Result.MassSolar[1] := AMassOrbiting;
end;

function GravitationalParameter(const AState: TSystemState): Double;
begin
  Result := GravitationalConstantAU3PerSolarMassDay2 *
    (AState.MassSolar[0] + AState.MassSolar[1]);
end;

procedure TestCircularOrbit;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := Sqrt(Mu);
    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckTrue(Elements.Regime = ortElliptic,
      'Circular orbit must be classified as elliptic.');
    CheckTrue(Elements.HasSemiMajorAxis,
      'Circular orbit must have a semi-major axis.');
    CheckTrue(Elements.HasPeriod, 'Circular orbit must have a period.');
    CheckTrue(Elements.HasApoapsis,
      'Circular orbit must have an apoapsis.');
    CheckNear(Elements.SemiMajorAxisAU, 1.0, 1.0E-12,
      'Circular semi-major axis is incorrect.');
    CheckNear(Elements.Eccentricity, 0.0, 1.0E-12,
      'Circular eccentricity is incorrect.');
    CheckNear(Elements.InclinationRad, 0.0, 1.0E-12,
      'Circular inclination is incorrect.');
    CheckNear(Elements.PeriodDays, 2.0 * Pi / Sqrt(Mu), 1.0E-10,
      'Circular period is incorrect.');
    CheckNear(Elements.PeriapsisDistanceAU, 1.0, 1.0E-12,
      'Circular periapsis is incorrect.');
    CheckNear(Elements.ApoapsisDistanceAU, 1.0, 1.0E-12,
      'Circular apoapsis is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestEllipticOrbitAtPeriapsis;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu, Eccentricity, SemiMajorAxis: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    Eccentricity := 0.2;
    SemiMajorAxis := 1.0;
    State.PositionXAU[1] := SemiMajorAxis * (1.0 - Eccentricity);
    State.VelocityYAUPerDay[1] := Sqrt(
      Mu * (1.0 + Eccentricity) /
      (SemiMajorAxis * (1.0 - Eccentricity)));
    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckTrue(Elements.Regime = ortElliptic,
      'Elliptic orbit classification is incorrect.');
    CheckNear(Elements.SemiMajorAxisAU, SemiMajorAxis, 1.0E-12,
      'Elliptic semi-major axis is incorrect.');
    CheckNear(Elements.Eccentricity, Eccentricity, 1.0E-12,
      'Elliptic eccentricity is incorrect.');
    CheckNear(Elements.PeriapsisDistanceAU, 0.8, 1.0E-12,
      'Elliptic periapsis is incorrect.');
    CheckNear(Elements.ApoapsisDistanceAU, 1.2, 1.0E-12,
      'Elliptic apoapsis is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestInclinedOrbit;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu, Inclination, Speed: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    Inclination := 30.0 * Pi / 180.0;
    Speed := Sqrt(1.5 * Mu);
    State.PositionXAU[1] := 0.8;
    State.VelocityYAUPerDay[1] := Speed * Cos(Inclination);
    State.VelocityZAUPerDay[1] := Speed * Sin(Inclination);
    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckNear(Elements.InclinationRad, Inclination, 1.0E-12,
      'Inclination is incorrect.');
    CheckNear(Elements.LongitudeAscendingNodeRad, 0.0, 1.0E-12,
      'Ascending node longitude is incorrect.');
    CheckNear(Elements.ArgumentPeriapsisRad, 0.0, 1.0E-12,
      'Argument of periapsis is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestOrbitalOrientationAndRelativeState;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu, Eccentricity, SemiMajorAxis, Periapsis, Speed: Double;
  Inclination, NodeLongitude, PeriapsisArgument: Double;
  CO, SO, CI, SI, CW, SW: Double;
  PX, PY, PZ, QX, QY, QZ: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    Eccentricity := 0.2;
    SemiMajorAxis := 1.0;
    Periapsis := SemiMajorAxis * (1.0 - Eccentricity);
    Inclination := 30.0 * Pi / 180.0;
    NodeLongitude := 40.0 * Pi / 180.0;
    PeriapsisArgument := 20.0 * Pi / 180.0;

    CO := Cos(NodeLongitude);
    SO := Sin(NodeLongitude);
    CI := Cos(Inclination);
    SI := Sin(Inclination);
    CW := Cos(PeriapsisArgument);
    SW := Sin(PeriapsisArgument);

    PX := CO * CW - SO * SW * CI;
    PY := SO * CW + CO * SW * CI;
    PZ := SW * SI;
    QX := -CO * SW - SO * CW * CI;
    QY := -SO * SW + CO * CW * CI;
    QZ := CW * SI;
    Speed := Sqrt(Mu * (1.0 + Eccentricity) / Periapsis);

    // Give the central body a non-zero position and velocity. The elements
    // must be derived from relative, not absolute, state vectors.
    State.PositionXAU[0] := 5.0;
    State.PositionYAU[0] := -2.0;
    State.PositionZAU[0] := 0.5;
    State.VelocityXAUPerDay[0] := 0.1;
    State.VelocityYAUPerDay[0] := -0.2;
    State.VelocityZAUPerDay[0] := 0.3;

    State.PositionXAU[1] := State.PositionXAU[0] + Periapsis * PX;
    State.PositionYAU[1] := State.PositionYAU[0] + Periapsis * PY;
    State.PositionZAU[1] := State.PositionZAU[0] + Periapsis * PZ;
    State.VelocityXAUPerDay[1] := State.VelocityXAUPerDay[0] + Speed * QX;
    State.VelocityYAUPerDay[1] := State.VelocityYAUPerDay[0] + Speed * QY;
    State.VelocityZAUPerDay[1] := State.VelocityZAUPerDay[0] + Speed * QZ;

    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckNear(Elements.InclinationRad, Inclination, 1.0E-12,
      'Inclination from relative state is incorrect.');
    CheckNear(Elements.LongitudeAscendingNodeRad, NodeLongitude, 1.0E-12,
      'Longitude of ascending node is incorrect.');
    CheckNear(Elements.ArgumentPeriapsisRad, PeriapsisArgument, 1.0E-12,
      'Argument of periapsis is incorrect.');
    CheckNear(Elements.Eccentricity, Eccentricity, 1.0E-12,
      'Eccentricity from rotated orbit is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestNegativeMassRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreateTwoBodyState(1.0, -0.1);
  try
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := 1.0;
    Raised := False;
    try
      TOrbitalElementsCalculator.Calculate(State, 0, 1);
    except
      on E: EArgumentException do
        Raised := True;
    end;
    CheckTrue(Raised, 'Negative selected mass must be rejected.');
  finally
    State.Free;
  end;
end;

procedure TestHyperbolicOrbit;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := Sqrt(3.0 * Mu);
    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckTrue(Elements.Regime = ortHyperbolic,
      'Hyperbolic orbit classification is incorrect.');
    CheckTrue(Elements.HasSemiMajorAxis,
      'Hyperbolic orbit must have a semi-major axis.');
    CheckTrue(not Elements.HasPeriod,
      'Hyperbolic orbit must not have a period.');
    CheckTrue(not Elements.HasApoapsis,
      'Hyperbolic orbit must not have an apoapsis.');
    CheckNear(Elements.Eccentricity, 2.0, 1.0E-12,
      'Hyperbolic eccentricity is incorrect.');
    CheckNear(Elements.SemiMajorAxisAU, -1.0, 1.0E-12,
      'Hyperbolic semi-major axis is incorrect.');
    CheckNear(Elements.PeriapsisDistanceAU, 1.0, 1.0E-12,
      'Hyperbolic periapsis is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestParabolicOrbit;
var
  State: TSystemState;
  Elements: TOrbitalElements;
  Mu: Double;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Mu := GravitationalParameter(State);
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := Sqrt(2.0 * Mu);
    Elements := TOrbitalElementsCalculator.Calculate(State, 0, 1);

    CheckTrue(Elements.Regime = ortParabolic,
      'Parabolic orbit classification is incorrect.');
    CheckTrue(not Elements.HasSemiMajorAxis,
      'Parabolic orbit must not have a finite semi-major axis.');
    CheckTrue(not Elements.HasPeriod,
      'Parabolic orbit must not have a period.');
    CheckTrue(not Elements.HasApoapsis,
      'Parabolic orbit must not have an apoapsis.');
    CheckNear(Elements.Eccentricity, 1.0, 1.0E-12,
      'Parabolic eccentricity is incorrect.');
    CheckNear(Elements.PeriapsisDistanceAU, 1.0, 1.0E-12,
      'Parabolic periapsis is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestInvalidIndicesRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    Raised := False;
    try
      TOrbitalElementsCalculator.Calculate(State, 0, 0);
    except
      on E: EArgumentException do
        Raised := True;
    end;
    CheckTrue(Raised, 'Identical body indices must be rejected.');

    Raised := False;
    try
      TOrbitalElementsCalculator.Calculate(State, 0, 2);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    CheckTrue(Raised, 'Out-of-range body index must be rejected.');
  finally
    State.Free;
  end;
end;

procedure TestRadialOrbitRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreateTwoBodyState(1.0, 0.001);
  try
    State.PositionXAU[1] := 1.0;
    State.VelocityXAUPerDay[1] := 0.01;
    Raised := False;
    try
      TOrbitalElementsCalculator.Calculate(State, 0, 1);
    except
      on E: EArgumentException do
        Raised := True;
    end;
    CheckTrue(Raised, 'Radial trajectory must be rejected.');
  finally
    State.Free;
  end;
end;

procedure TestZeroCombinedMassRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := CreateTwoBodyState(0.0, 0.0);
  try
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := 1.0;
    Raised := False;
    try
      TOrbitalElementsCalculator.Calculate(State, 0, 1);
    except
      on E: EArgumentException do
        Raised := True;
    end;
    CheckTrue(Raised, 'Zero combined mass must be rejected.');
  finally
    State.Free;
  end;
end;

procedure RunOrbitalElementsTests;
begin
  TestCircularOrbit;
  TestEllipticOrbitAtPeriapsis;
  TestInclinedOrbit;
  TestOrbitalOrientationAndRelativeState;
  TestNegativeMassRejected;
  TestHyperbolicOrbit;
  TestParabolicOrbit;
  TestInvalidIndicesRejected;
  TestRadialOrbitRejected;
  TestZeroCombinedMassRejected;
end;

end.
