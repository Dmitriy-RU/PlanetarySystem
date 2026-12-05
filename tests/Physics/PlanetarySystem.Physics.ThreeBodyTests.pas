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

procedure RunThreeBodyPerturbationTests;
begin
  TestMutualPerturbationsChangeOsculatingElements;
end;

end.
