unit PlanetarySystem.Physics.Diagnostics.System;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types;

type
  TSystemDiagnosticsData = record
    KineticEnergy: Double;
    PotentialEnergy: Double;
    TotalEnergy: Double;
    LinearMomentum: TVector3D;
    AngularMomentum: TVector3D;
  end;

  TSystemDiagnostics = class sealed
  public
    // Energy: solar-mass * AU^2 / day^2.
    // Linear momentum: solar-mass * AU / day.
    // Angular momentum: solar-mass * AU^2 / day.
    class function Calculate(
      const AState: TSystemState): TSystemDiagnosticsData; static;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

procedure RequireFinite(const AValue: Double; const AMessage: string);
begin
  if not IsFiniteValue(AValue) then
    raise EArgumentException.Create(AMessage);
end;

class function TSystemDiagnostics.Calculate(
  const AState: TSystemState): TSystemDiagnosticsData;
var
  I, J, Count: Integer;
  MassI, MassJ: Double;
  X, Y, Z, VX, VY, VZ: Double;
  DX, DY, DZ, DistanceSquared, Distance: Double;
  SpeedSquared, PairPotential: Double;
  G: Double;
  ErrorText: string;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);

  RequireFinite(AState.TimeDays, 'System time must be finite.');

  Result := Default(TSystemDiagnosticsData);
  Count := AState.BodyCount;
  G := GravitationalConstantAU3PerSolarMassDay2;

  for I := 0 to Count - 1 do
  begin
    MassI := AState.MassSolar[I];
    if not IsFiniteValue(MassI) or (MassI < 0.0) then
      raise EArgumentException.CreateFmt('Body %d has an invalid mass.', [I]);

    X := AState.PositionXAU[I];
    Y := AState.PositionYAU[I];
    Z := AState.PositionZAU[I];
    VX := AState.VelocityXAUPerDay[I];
    VY := AState.VelocityYAUPerDay[I];
    VZ := AState.VelocityZAUPerDay[I];

    if not IsFiniteValue(X) or not IsFiniteValue(Y) or
       not IsFiniteValue(Z) then
      raise EArgumentException.CreateFmt(
        'Body %d has a non-finite position.', [I]);

    if not IsFiniteValue(VX) or not IsFiniteValue(VY) or
       not IsFiniteValue(VZ) then
      raise EArgumentException.CreateFmt(
        'Body %d has a non-finite velocity.', [I]);

    SpeedSquared := VX * VX + VY * VY + VZ * VZ;
    RequireFinite(SpeedSquared,
      Format('Body %d has a non-finite speed squared.', [I]));
    Result.KineticEnergy := Result.KineticEnergy +
      0.5 * MassI * SpeedSquared;

    Result.LinearMomentum.X := Result.LinearMomentum.X + MassI * VX;
    Result.LinearMomentum.Y := Result.LinearMomentum.Y + MassI * VY;
    Result.LinearMomentum.Z := Result.LinearMomentum.Z + MassI * VZ;

    Result.AngularMomentum.X := Result.AngularMomentum.X +
      MassI * (Y * VZ - Z * VY);
    Result.AngularMomentum.Y := Result.AngularMomentum.Y +
      MassI * (Z * VX - X * VZ);
    Result.AngularMomentum.Z := Result.AngularMomentum.Z +
      MassI * (X * VY - Y * VX);
  end;

  // Newtonian pair potential energy. Each pair is included exactly once.
  for I := 0 to Count - 2 do
    for J := I + 1 to Count - 1 do
    begin
      DX := AState.PositionXAU[J] - AState.PositionXAU[I];
      DY := AState.PositionYAU[J] - AState.PositionYAU[I];
      DZ := AState.PositionZAU[J] - AState.PositionZAU[I];
      DistanceSquared := DX * DX + DY * DY + DZ * DZ;

      if not IsFiniteValue(DistanceSquared) or (DistanceSquared <= 0.0) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid separation.', [I, J]);

      Distance := Sqrt(DistanceSquared);
      MassI := AState.MassSolar[I];
      MassJ := AState.MassSolar[J];
      PairPotential := -G * MassI * MassJ / Distance;
      Result.PotentialEnergy := Result.PotentialEnergy + PairPotential;
    end;

  Result.TotalEnergy := Result.KineticEnergy + Result.PotentialEnergy;

  RequireFinite(Result.KineticEnergy, 'Kinetic energy is not finite.');
  RequireFinite(Result.PotentialEnergy, 'Potential energy is not finite.');
  RequireFinite(Result.TotalEnergy, 'Total energy is not finite.');
  RequireFinite(Result.LinearMomentum.X, 'Linear momentum is not finite.');
  RequireFinite(Result.LinearMomentum.Y, 'Linear momentum is not finite.');
  RequireFinite(Result.LinearMomentum.Z, 'Linear momentum is not finite.');
  RequireFinite(Result.AngularMomentum.X, 'Angular momentum is not finite.');
  RequireFinite(Result.AngularMomentum.Y, 'Angular momentum is not finite.');
  RequireFinite(Result.AngularMomentum.Z, 'Angular momentum is not finite.');
end;

end.
