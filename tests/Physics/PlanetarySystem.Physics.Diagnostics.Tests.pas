unit PlanetarySystem.Physics.Diagnostics.Tests;

interface

procedure RunSystemDiagnosticsTests;

implementation

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Physics.Integrators.Leapfrog,
  PlanetarySystem.Physics.Diagnostics.System;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if IsNan(AActual) or IsInfinite(AActual) or
     (Abs(AActual - AExpected) > ATolerance) then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

function VectorLength(const AVector: TVector3D): Double;
begin
  Result := Sqrt(Sqr(AVector.X) + Sqr(AVector.Y) + Sqr(AVector.Z));
end;

procedure TestKnownDiagnosticValues;
var
  State: TSystemState;
  Values: TSystemDiagnosticsData;
  G: Double;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    State.MassSolar[0] := 2.0;
    State.MassSolar[1] := 3.0;
    State.PositionXAU[1] := 2.0;
    State.VelocityYAUPerDay[0] := 1.0;
    State.VelocityYAUPerDay[1] := 3.0;

    Values := TSystemDiagnostics.Calculate(State);
    G := GravitationalConstantAU3PerSolarMassDay2;

    CheckNear(Values.KineticEnergy, 14.5, 1.0E-14,
      'Kinetic energy is incorrect.');
    CheckNear(Values.PotentialEnergy, -3.0 * G, 1.0E-15,
      'Potential energy is incorrect.');
    CheckNear(Values.TotalEnergy, 14.5 - 3.0 * G, 1.0E-14,
      'Total energy is incorrect.');

    CheckNear(Values.LinearMomentum.X, 0.0, 0.0,
      'Linear momentum X is incorrect.');
    CheckNear(Values.LinearMomentum.Y, 11.0, 1.0E-14,
      'Linear momentum Y is incorrect.');
    CheckNear(Values.LinearMomentum.Z, 0.0, 0.0,
      'Linear momentum Z is incorrect.');

    CheckNear(Values.AngularMomentum.X, 0.0, 0.0,
      'Angular momentum X is incorrect.');
    CheckNear(Values.AngularMomentum.Y, 0.0, 0.0,
      'Angular momentum Y is incorrect.');
    CheckNear(Values.AngularMomentum.Z, 18.0, 1.0E-14,
      'Angular momentum Z is incorrect.');
  finally
    State.Free;
  end;
end;

procedure TestDiagnosticsConservedDuringLongOrbit;
var
  State: TSystemState;
  InitialValues, Values: TSystemDiagnosticsData;
  G, TotalMass, RelativeVelocity, MaxRelativeEnergyError: Double;
  InitialAngularMomentum: Double;
  I: Integer;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    G := GravitationalConstantAU3PerSolarMassDay2;
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.001;
    TotalMass := State.MassSolar[0] + State.MassSolar[1];
    RelativeVelocity := Sqrt(G * TotalMass);

    State.PositionXAU[0] := -State.MassSolar[1] / TotalMass;
    State.PositionXAU[1] := State.MassSolar[0] / TotalMass;
    State.VelocityYAUPerDay[0] :=
      -State.MassSolar[1] / TotalMass * RelativeVelocity;
    State.VelocityYAUPerDay[1] :=
      State.MassSolar[0] / TotalMass * RelativeVelocity;

    InitialValues := TSystemDiagnostics.Calculate(State);
    InitialAngularMomentum := VectorLength(InitialValues.AngularMomentum);
    MaxRelativeEnergyError := 0.0;

    for I := 1 to 5000 do
    begin
      TLeapfrogIntegrator.Step(State, 2.0);
      Values := TSystemDiagnostics.Calculate(State);
      MaxRelativeEnergyError := Max(MaxRelativeEnergyError,
        Abs((Values.TotalEnergy - InitialValues.TotalEnergy) /
          InitialValues.TotalEnergy));

      CheckNear(Values.LinearMomentum.X,
        InitialValues.LinearMomentum.X, 1.0E-14,
        'Linear momentum X drifted.');
      CheckNear(Values.LinearMomentum.Y,
        InitialValues.LinearMomentum.Y, 1.0E-14,
        'Linear momentum Y drifted.');
      CheckNear(Values.LinearMomentum.Z,
        InitialValues.LinearMomentum.Z, 1.0E-14,
        'Linear momentum Z drifted.');
      CheckNear(Values.AngularMomentum.X,
        InitialValues.AngularMomentum.X, 1.0E-14,
        'Angular momentum X drifted.');
      CheckNear(Values.AngularMomentum.Y,
        InitialValues.AngularMomentum.Y, 1.0E-14,
        'Angular momentum Y drifted.');
      CheckNear(Values.AngularMomentum.Z,
        InitialValues.AngularMomentum.Z, 1.0E-14,
        'Angular momentum Z drifted.');

      if Abs((VectorLength(Values.AngularMomentum) -
        InitialAngularMomentum) / InitialAngularMomentum) > 1.0E-10 then
        raise Exception.Create('Angular momentum drift exceeded its limit.');
    end;

    if MaxRelativeEnergyError > 1.0E-6 then
      raise Exception.CreateFmt(
        'Relative energy error exceeded limit: %.8g',
        [MaxRelativeEnergyError]);
  finally
    State.Free;
  end;
end;

procedure TestOverflowRejected;
var
  State: TSystemState;
  Values: TSystemDiagnosticsData;
  Raised: Boolean;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(1);
    State.VelocityXAUPerDay[0] := 1.0E308;
    Raised := False;
    try
      Values := TSystemDiagnostics.Calculate(State);
    except
      on E: EArgumentException do
        Raised := True;
    end;

    if not Raised then
      raise Exception.Create('Non-finite kinetic energy must be rejected.');
  finally
    State.Free;
  end;
end;

procedure RunSystemDiagnosticsTests;
begin
  TestKnownDiagnosticValues;
  TestDiagnosticsConservedDuringLongOrbit;
  TestOverflowRejected;
end;

end.
