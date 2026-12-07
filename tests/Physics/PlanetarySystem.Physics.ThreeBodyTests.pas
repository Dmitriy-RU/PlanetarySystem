unit PlanetarySystem.Physics.ThreeBodyTests;

interface

procedure RunThreeBodyPerturbationTests;

implementation

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Physics.Integrators.Leapfrog,
  PlanetarySystem.Physics.Diagnostics.System,
  PlanetarySystem.Physics.Orbits.Elements;

type
  TTestProc = procedure;

procedure RunTest(const AName: string; ATest: TTestProc;
  var APassed, AFailed: Integer);
begin
  Write('[RUN ] ', AName, ' ... ');
  try
    ATest;
    Inc(APassed);
    Writeln('PASS');
  except
    on E: Exception do
    begin
      Inc(AFailed);
      Writeln('FAIL');
      Writeln('       ', E.ClassName, ': ', E.Message);
    end;
  end;
end;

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

function CreateThreeBodySystem: TSystemState;
var
  InnerMass, OuterMass, TotalMass: Double;
  InnerVelocity, OuterVelocity: Double;
  CenterX, CenterVelocityY: Double;
begin
  Result := TSystemState.Create;
  try
    Result.SetBodyCount(3);
    InnerMass := 0.001;
    OuterMass := 0.0005;
    TotalMass := 1.0 + InnerMass + OuterMass;

    InnerVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + InnerMass));
    OuterVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + OuterMass) / 1.6);

    CenterX := (InnerMass - 1.6 * OuterMass) / TotalMass;
    CenterVelocityY := (InnerMass * InnerVelocity -
      OuterMass * OuterVelocity) / TotalMass;

    Result.BodyInfo[0].Id := 1;
    Result.BodyInfo[0].Name := 'Star';
    Result.BodyInfo[0].Kind := bkStar;
    Result.MassSolar[0] := 1.0;
    Result.PositionXAU[0] := -CenterX;
    Result.VelocityYAUPerDay[0] := -CenterVelocityY;

    Result.BodyInfo[1].Id := 2;
    Result.BodyInfo[1].Name := 'Inner planet';
    Result.BodyInfo[1].Kind := bkPlanet;
    Result.MassSolar[1] := InnerMass;
    Result.PositionXAU[1] := 1.0 - CenterX;
    Result.VelocityYAUPerDay[1] := InnerVelocity - CenterVelocityY;

    Result.BodyInfo[2].Id := 3;
    Result.BodyInfo[2].Name := 'Outer planet';
    Result.BodyInfo[2].Kind := bkPlanet;
    Result.MassSolar[2] := OuterMass;
    Result.PositionXAU[2] := -1.6 - CenterX;
    Result.VelocityYAUPerDay[2] := -OuterVelocity - CenterVelocityY;
  except
    Result.Free;
    raise;
  end;
end;

procedure TestMutualPerturbationsChangeOsculatingElements;
var
  State: TSystemState;
  InitialDiagnostics, Diagnostics: TSystemDiagnosticsData;
  InitialInner, InitialOuter, FinalInner, FinalOuter: TOrbitalElements;
  MaxRelativeEnergyError, RelativeEnergyError: Double;
  I: Integer;
begin
  State := CreateThreeBodySystem;
  try
    InitialDiagnostics := TSystemDiagnostics.Calculate(State);
    InitialInner := TOrbitalElementsCalculator.Calculate(State, 0, 1);
    InitialOuter := TOrbitalElementsCalculator.Calculate(State, 0, 2);
    MaxRelativeEnergyError := 0.0;

    // About 548 simulated years. Both planets have non-zero mass and
    // participate in every direct-gravity evaluation.
    for I := 1 to 200000 do
    begin
      TLeapfrogIntegrator.Step(State, 1.0);

      if (I mod 1000) = 0 then
      begin
        Diagnostics := TSystemDiagnostics.Calculate(State);
        RelativeEnergyError := Abs(
          (Diagnostics.TotalEnergy - InitialDiagnostics.TotalEnergy) /
          InitialDiagnostics.TotalEnergy);
        MaxRelativeEnergyError := Max(MaxRelativeEnergyError,
          RelativeEnergyError);
      end;
    end;

    FinalInner := TOrbitalElementsCalculator.Calculate(State, 0, 1);
    FinalOuter := TOrbitalElementsCalculator.Calculate(State, 0, 2);
    Diagnostics := TSystemDiagnostics.Calculate(State);

    CheckTrue(Abs(FinalInner.Eccentricity -
      InitialInner.Eccentricity) > 1.0E-3,
      'The inner planet did not show a measurable eccentricity change.');
    CheckTrue(Abs(FinalOuter.Eccentricity -
      InitialOuter.Eccentricity) > 1.0E-3,
      'The outer planet did not show a measurable eccentricity change.');
    CheckTrue(Abs(FinalInner.SemiMajorAxisAU -
      InitialInner.SemiMajorAxisAU) > 1.0E-4,
      'The inner planet did not show a measurable semi-major-axis change.');
    CheckTrue(Abs(FinalOuter.SemiMajorAxisAU -
      InitialOuter.SemiMajorAxisAU) > 1.0E-4,
      'The outer planet did not show a measurable semi-major-axis change.');

    CheckTrue(MaxRelativeEnergyError < 1.0E-5,
      Format('Three-body relative energy error exceeded limit: %.8g',
        [MaxRelativeEnergyError]));

    CheckNear(Diagnostics.LinearMomentum.X,
      InitialDiagnostics.LinearMomentum.X, 1.0E-12,
      'Three-body linear momentum X drifted.');
    CheckNear(Diagnostics.LinearMomentum.Y,
      InitialDiagnostics.LinearMomentum.Y, 1.0E-12,
      'Three-body linear momentum Y drifted.');
    CheckNear(Diagnostics.LinearMomentum.Z,
      InitialDiagnostics.LinearMomentum.Z, 1.0E-12,
      'Three-body linear momentum Z drifted.');

    CheckNear(Diagnostics.AngularMomentum.X,
      InitialDiagnostics.AngularMomentum.X, 1.0E-12,
      'Three-body angular momentum X drifted.');
    CheckNear(Diagnostics.AngularMomentum.Y,
      InitialDiagnostics.AngularMomentum.Y, 1.0E-12,
      'Three-body angular momentum Y drifted.');
    CheckNear(Diagnostics.AngularMomentum.Z,
      InitialDiagnostics.AngularMomentum.Z, 1.0E-12,
      'Three-body angular momentum Z drifted.');
  finally
    State.Free;
  end;
end;

function CreateStarPlanetSatelliteSystem(
  const ASatelliteDistanceAU: Double): TSystemState;
const
  StarMassSolar = 1.0;
  PlanetMassSolar = 3.0034896E-6;
  SatelliteMassSolar = 3.694E-8;
var
  PairMass, BarycenterSpeed, RelativeSpeed: Double;
begin
  Result := TSystemState.Create;
  try
    Result.SetBodyCount(3);
    PairMass := PlanetMassSolar + SatelliteMassSolar;
    BarycenterSpeed := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 *
      (StarMassSolar + PairMass));
    RelativeSpeed := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * PairMass /
      ASatelliteDistanceAU);

    Result.BodyInfo[0].Id := 1;
    Result.BodyInfo[0].Name := 'Sun';
    Result.BodyInfo[0].Kind := bkStar;
    Result.MassSolar[0] := StarMassSolar;

    Result.BodyInfo[1].Id := 2;
    Result.BodyInfo[1].Name := 'Earth';
    Result.BodyInfo[1].Kind := bkPlanet;
    Result.MassSolar[1] := PlanetMassSolar;
    Result.PositionXAU[1] := 1.0 -
      SatelliteMassSolar / PairMass * ASatelliteDistanceAU;
    Result.VelocityYAUPerDay[1] := BarycenterSpeed -
      SatelliteMassSolar / PairMass * RelativeSpeed;

    Result.BodyInfo[2].Id := 3;
    Result.BodyInfo[2].Name := 'Moon';
    Result.BodyInfo[2].Kind := bkNaturalSatellite;
    Result.MassSolar[2] := SatelliteMassSolar;
    Result.PositionXAU[2] := 1.0 +
      PlanetMassSolar / PairMass * ASatelliteDistanceAU;
    Result.VelocityYAUPerDay[2] := BarycenterSpeed +
      PlanetMassSolar / PairMass * RelativeSpeed;
  except
    Result.Free;
    raise;
  end;
end;

function DistanceBetweenBodies(const AState: TSystemState;
  const AIndexA, AIndexB: Integer): Double;
var
  DX, DY, DZ: Double;
begin
  DX := AState.PositionXAU[AIndexB] - AState.PositionXAU[AIndexA];
  DY := AState.PositionYAU[AIndexB] - AState.PositionYAU[AIndexA];
  DZ := AState.PositionZAU[AIndexB] - AState.PositionZAU[AIndexA];
  Result := Sqrt(Sqr(DX) + Sqr(DY) + Sqr(DZ));
end;

procedure TestMoonLikeSatelliteRemainsBound;
const
  SatelliteDistanceAU = 0.00256955529;
  StepDays = 0.1;
  StepCount = 36525; // Ten years.
var
  State: TSystemState;
  InitialDistance, CurrentDistance, MinDistance, MaxDistance: Double;
  I: Integer;
begin
  State := CreateStarPlanetSatelliteSystem(SatelliteDistanceAU);
  try
    InitialDistance := DistanceBetweenBodies(State, 1, 2);
    MinDistance := InitialDistance;
    MaxDistance := InitialDistance;

    // Integrate the complete Sun-Earth-Moon system, including stellar tides.
    for I := 1 to StepCount do
    begin
      TLeapfrogIntegrator.Step(State, StepDays);
      CurrentDistance := DistanceBetweenBodies(State, 1, 2);
      MinDistance := Min(MinDistance, CurrentDistance);
      MaxDistance := Max(MaxDistance, CurrentDistance);
    end;

    CheckTrue(MinDistance > 0.9 * InitialDistance,
      'Moon-like satellite approached the parent planet too closely.');
    CheckTrue(MaxDistance < 1.1 * InitialDistance,
      'Moon-like satellite drifted away from its expected orbit.');
  finally
    State.Free;
  end;
end;

procedure TestSatelliteOutsideStableRegionEscapes;
const
  HillRadiusAU = 0.0100038758309327;
  SatelliteDistanceAU = 0.6 * HillRadiusAU;
  StepDays = 0.1;
  StepCount = 3653; // Slightly more than one year.
var
  State: TSystemState;
  InitialDistance, FinalDistance: Double;
  I: Integer;
begin
  State := CreateStarPlanetSatelliteSystem(SatelliteDistanceAU);
  try
    InitialDistance := DistanceBetweenBodies(State, 1, 2);

    // A circular two-body initial orbit at 0.6 Hill radii is unstable
    // under the central star's perturbation in this prograde configuration.
    for I := 1 to StepCount do
      TLeapfrogIntegrator.Step(State, StepDays);

    FinalDistance := DistanceBetweenBodies(State, 1, 2);
    CheckTrue(FinalDistance > 5.0 * InitialDistance,
      Format('The satellite outside the stable region did not escape: ' +
        'initial %.8g AU, final %.8g AU.',
        [InitialDistance, FinalDistance]));
  finally
    State.Free;
  end;
end;

procedure RunThreeBodyPerturbationTests;
var
  Passed, Failed: Integer;
begin
  Passed := 0;
  Failed := 0;

  RunTest('Mutual perturbations change orbital elements',
    TestMutualPerturbationsChangeOsculatingElements, Passed, Failed);
  RunTest('Moon-like satellite remains bound',
    TestMoonLikeSatelliteRemainsBound, Passed, Failed);
  RunTest('Satellite outside stable region escapes',
    TestSatelliteOutsideStableRegionEscapes, Passed, Failed);

  if Failed > 0 then
    raise Exception.CreateFmt('%d of %d three-body tests failed.',
      [Failed, Passed + Failed]);
end;

end.
