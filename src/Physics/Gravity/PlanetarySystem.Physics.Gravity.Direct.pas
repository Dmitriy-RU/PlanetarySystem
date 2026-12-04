unit PlanetarySystem.Physics.Gravity.Direct;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types;

type
  TDirectGravity = class sealed
  public
    // Calculates Newtonian point-mass accelerations in AU/day^2.
    // The output array is resized only when its current length is incorrect,
    // allowing callers to reuse the buffer between integration steps.
    class procedure CalculateAccelerations(
      const AState: TSystemState;
      var AAccelerations: TArray<TVector3D>); static;
  end;

implementation

uses
  System.Math,
  System.SysUtils;

class procedure TDirectGravity.CalculateAccelerations(
  const AState: TSystemState;
  var AAccelerations: TArray<TVector3D>);
var
  I, J, Count: Integer;
  DX, DY, DZ: Double;
  DistanceSquared, InverseDistanceCubed: Double;
  MassI, MassJ, FactorI, FactorJ: Double;
  ErrorText: string;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);

  Count := AState.BodyCount;
  if Length(AAccelerations) <> Count then
    SetLength(AAccelerations, Count);

  for I := 0 to Count - 1 do
  begin
    AAccelerations[I].X := 0.0;
    AAccelerations[I].Y := 0.0;
    AAccelerations[I].Z := 0.0;

    MassI := AState.MassSolar[I];
    if IsNan(MassI) or IsInfinite(MassI) or (MassI < 0.0) then
      raise EArgumentException.CreateFmt(
        'Body %d has an invalid mass.', [I]);

    if IsNan(AState.PositionXAU[I]) or IsInfinite(AState.PositionXAU[I]) or
       IsNan(AState.PositionYAU[I]) or IsInfinite(AState.PositionYAU[I]) or
       IsNan(AState.PositionZAU[I]) or IsInfinite(AState.PositionZAU[I]) then
      raise EArgumentException.CreateFmt(
        'Body %d has a non-finite position.', [I]);
  end;

  // Process each pair once. Applying equal and opposite forces to the pair
  // preserves total linear momentum up to floating-point rounding.
  for I := 0 to Count - 2 do
  begin
    MassI := AState.MassSolar[I];

    for J := I + 1 to Count - 1 do
    begin
      MassJ := AState.MassSolar[J];

      DX := AState.PositionXAU[J] - AState.PositionXAU[I];
      DY := AState.PositionYAU[J] - AState.PositionYAU[I];
      DZ := AState.PositionZAU[J] - AState.PositionZAU[I];

      DistanceSquared := DX * DX + DY * DY + DZ * DZ;
      if (DistanceSquared <= 0.0) or IsNan(DistanceSquared) or
         IsInfinite(DistanceSquared) then
        raise EArgumentException.CreateFmt(
          'Bodies %d and %d have an invalid separation.', [I, J]);

      InverseDistanceCubed :=
        1.0 / (DistanceSquared * Sqrt(DistanceSquared));

      FactorI := GravitationalConstantAU3PerSolarMassDay2 *
        MassJ * InverseDistanceCubed;
      FactorJ := GravitationalConstantAU3PerSolarMassDay2 *
        MassI * InverseDistanceCubed;

      AAccelerations[I].X := AAccelerations[I].X + FactorI * DX;
      AAccelerations[I].Y := AAccelerations[I].Y + FactorI * DY;
      AAccelerations[I].Z := AAccelerations[I].Z + FactorI * DZ;

      AAccelerations[J].X := AAccelerations[J].X - FactorJ * DX;
      AAccelerations[J].Y := AAccelerations[J].Y - FactorJ * DY;
      AAccelerations[J].Z := AAccelerations[J].Z - FactorJ * DZ;
    end;
  end;
end;

end.
