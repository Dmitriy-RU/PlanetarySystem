unit PlanetarySystem.Simulation.InitialState;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Scenario;

type
  // Converts the editor's logical scenario into the physical state consumed
  // by the simulation engine. The returned state is owned by the caller.
  TScenarioInitialStateBuilder = class sealed
  public
    class function Build(const AScenario: TScenario): TSystemState; static;
  end;

implementation

uses
  System.Generics.Collections,
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

procedure RequireFinite(const AValue: Double; const AMessage: string);
begin
  if not IsFiniteValue(AValue) then
    raise EArgumentException.Create(AMessage);
end;

procedure RotateFromOrbitalPlane(const AX, AY, AVX, AVY,
  AArgumentPeriapsisRad, AInclinationRad: Double;
  out APosition, AVelocity: TVector3D);
var
  Cw, Sw, Ci, Si: Double;
  X1, Y1, VX1, VY1: Double;
begin
  Cw := Cos(AArgumentPeriapsisRad);
  Sw := Sin(AArgumentPeriapsisRad);
  Ci := Cos(AInclinationRad);
  Si := Sin(AInclinationRad);

  // Rz(argument of periapsis), followed by Rx(inclination).
  X1 := AX * Cw - AY * Sw;
  Y1 := AX * Sw + AY * Cw;
  VX1 := AVX * Cw - AVY * Sw;
  VY1 := AVX * Sw + AVY * Cw;

  APosition.X := X1;
  APosition.Y := Y1 * Ci;
  APosition.Z := Y1 * Si;
  AVelocity.X := VX1;
  AVelocity.Y := VY1 * Ci;
  AVelocity.Z := VY1 * Si;
end;

procedure BuildRelativeOrbit(const AOrbit: TScenarioOrbitDefinition;
  const APrimaryMassSolar, AOrbitingMassSolar: Double;
  out APosition, AVelocity: TVector3D);
var
  Mu, A, E, P, Q, BigQ, Radius, Denominator: Double;
  SpeedScale, Nu, Direction, TangentialSign: Double;
  X, Y, VX, VY: Double;
begin
  Mu := GravitationalConstantAU3PerSolarMassDay2 *
    (APrimaryMassSolar + AOrbitingMassSolar);
  RequireFinite(Mu, 'The orbital gravitational parameter is not finite.');
  if Mu <= 0.0 then
    raise EArgumentException.Create(
      'The combined mass of the orbiting bodies must be positive.');

  if AOrbit.Mode = somInitialVelocity then
  begin
    Radius := AOrbit.InitialRadiusAU;
    Direction := DegToRad(AOrbit.DirectionAngleDeg);
    TangentialSign := 1.0;
    if not AOrbit.Prograde then
      TangentialSign := -1.0;

    X := Radius;
    Y := 0.0;
    VX := AOrbit.InitialSpeedAUPerDay * Cos(Direction);
    VY := AOrbit.InitialSpeedAUPerDay * Sin(Direction) * TangentialSign;
    RotateFromOrbitalPlane(X, Y, VX, VY, 0.0,
      AOrbit.InclinationRad, APosition, AVelocity);
    Exit;
  end;

  E := AOrbit.Eccentricity;
  case AOrbit.SizeMode of
    osmSemiMajorAxis:
      begin
        A := AOrbit.SemiMajorAxisAU;
        P := A * (1.0 - Sqr(E));
      end;
    osmPeriod:
      begin
        A := Power(Mu * Sqr(AOrbit.PeriodDays / (2.0 * Pi)), 1.0 / 3.0);
        P := A * (1.0 - Sqr(E));
      end;
    osmPeriapsis:
      begin
        Q := AOrbit.PeriapsisAU;
        P := Q * (1.0 + E);
        if E = 1.0 then
          A := 0.0
        else
          A := Q / (1.0 - E);
      end;
    osmApoapsis:
      begin
        BigQ := AOrbit.ApoapsisAU;
        A := BigQ / (1.0 + E);
        P := A * (1.0 - Sqr(E));
      end;
    osmPeriapsisAndApoapsis:
      begin
        Q := AOrbit.PeriapsisAU;
        BigQ := AOrbit.ApoapsisAU;
        A := 0.5 * (Q + BigQ);
        E := (BigQ - Q) / (BigQ + Q);
        P := Q * (1.0 + E);
      end;
  else
    raise EArgumentException.Create('Unsupported orbital size mode.');
  end;

  RequireFinite(P, 'The semi-latus rectum is not finite.');
  if P <= 0.0 then
    raise EArgumentException.Create(
      'The selected orbital parameters do not define a physical conic.');

  Nu := AOrbit.TrueAnomalyRad;
  Denominator := 1.0 + E * Cos(Nu);
  RequireFinite(Denominator, 'The orbital radius denominator is not finite.');
  if Denominator <= 0.0 then
    raise EArgumentException.Create(
      'The true anomaly is outside the physically valid range for this orbit.');

  Radius := P / Denominator;
  SpeedScale := Sqrt(Mu / P);
  X := Radius * Cos(Nu);
  Y := Radius * Sin(Nu);
  VX := -SpeedScale * Sin(Nu);
  VY := SpeedScale * (E + Cos(Nu));

  RotateFromOrbitalPlane(X, Y, VX, VY,
    AOrbit.ArgumentPeriapsisRad, AOrbit.InclinationRad,
    APosition, AVelocity);
end;

procedure AddRelativeState(const AState: TSystemState;
  const ABodyIndex, APrimaryIndex: Integer;
  const ARelativePosition, ARelativeVelocity: TVector3D);
begin
  AState.PositionXAU[ABodyIndex] :=
    AState.PositionXAU[APrimaryIndex] + ARelativePosition.X;
  AState.PositionYAU[ABodyIndex] :=
    AState.PositionYAU[APrimaryIndex] + ARelativePosition.Y;
  AState.PositionZAU[ABodyIndex] :=
    AState.PositionZAU[APrimaryIndex] + ARelativePosition.Z;

  AState.VelocityXAUPerDay[ABodyIndex] :=
    AState.VelocityXAUPerDay[APrimaryIndex] + ARelativeVelocity.X;
  AState.VelocityYAUPerDay[ABodyIndex] :=
    AState.VelocityYAUPerDay[APrimaryIndex] + ARelativeVelocity.Y;
  AState.VelocityZAUPerDay[ABodyIndex] :=
    AState.VelocityZAUPerDay[APrimaryIndex] + ARelativeVelocity.Z;
end;

procedure ShiftToBarycentricFrame(const AState: TSystemState);
var
  I: Integer;
  TotalMass, CenterX, CenterY, CenterZ: Double;
  CenterVX, CenterVY, CenterVZ: Double;
begin
  TotalMass := 0.0;
  CenterX := 0.0;
  CenterY := 0.0;
  CenterZ := 0.0;
  CenterVX := 0.0;
  CenterVY := 0.0;
  CenterVZ := 0.0;

  for I := 0 to AState.BodyCount - 1 do
  begin
    TotalMass := TotalMass + AState.MassSolar[I];
    CenterX := CenterX + AState.MassSolar[I] * AState.PositionXAU[I];
    CenterY := CenterY + AState.MassSolar[I] * AState.PositionYAU[I];
    CenterZ := CenterZ + AState.MassSolar[I] * AState.PositionZAU[I];
    CenterVX := CenterVX + AState.MassSolar[I] * AState.VelocityXAUPerDay[I];
    CenterVY := CenterVY + AState.MassSolar[I] * AState.VelocityYAUPerDay[I];
    CenterVZ := CenterVZ + AState.MassSolar[I] * AState.VelocityZAUPerDay[I];
  end;

  if (AState.BodyCount = 0) or (TotalMass <= 0.0) then
    Exit;

  CenterX := CenterX / TotalMass;
  CenterY := CenterY / TotalMass;
  CenterZ := CenterZ / TotalMass;
  CenterVX := CenterVX / TotalMass;
  CenterVY := CenterVY / TotalMass;
  RequireFinite(TotalMass, 'The total system mass is not finite.');
  if TotalMass <= 0.0 then
    raise EArgumentException.Create('The total system mass must be positive.');
  CenterVZ := CenterVZ / TotalMass;

  for I := 0 to AState.BodyCount - 1 do
  begin
    AState.PositionXAU[I] := AState.PositionXAU[I] - CenterX;
    AState.PositionYAU[I] := AState.PositionYAU[I] - CenterY;
    AState.PositionZAU[I] := AState.PositionZAU[I] - CenterZ;
    AState.VelocityXAUPerDay[I] :=
      AState.VelocityXAUPerDay[I] - CenterVX;
    AState.VelocityYAUPerDay[I] :=
      AState.VelocityYAUPerDay[I] - CenterVY;
    AState.VelocityZAUPerDay[I] :=
      AState.VelocityZAUPerDay[I] - CenterVZ;
  end;
end;

class function TScenarioInitialStateBuilder.Build(
  const AScenario: TScenario): TSystemState;
var
  ErrorText: string;
  I, PrimaryIndex, Pass, PendingCount: Integer;
  Body, Primary: TScenarioBody;
  RelativePosition, RelativeVelocity: TVector3D;
  BodyIndexById: TDictionary<UInt64, Integer>;
  IsPlaced: TArray<Boolean>;
begin
  if AScenario = nil then
    raise EArgumentNilException.Create('AScenario');
  if not AScenario.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid scenario: ' + ErrorText);

  Result := TSystemState.Create;
  try
    Result.TimeDays := 0.0;
    Result.SetBodyCount(AScenario.BodyCount);
    BodyIndexById := TDictionary<UInt64, Integer>.Create;
    try
      SetLength(IsPlaced, AScenario.BodyCount);

      for I := 0 to AScenario.BodyCount - 1 do
      begin
        Body := AScenario.Bodies[I];
        Result.BodyInfo[I].Id := Body.Id;
        Result.BodyInfo[I].Name := Body.Name;
        Result.BodyInfo[I].Kind := Body.Kind;
        Result.BodyInfo[I].ParentBodyId := Body.ParentBodyId;
        Result.MassSolar[I] := Body.MassSolar;
        Result.RadiusAU[I] := Body.PhysicalRadiusAU;
        BodyIndexById.Add(UInt64(Body.Id), I);
      end;

      if AScenario.BodyCount = 0 then
      begin
        if not Result.Validate(ErrorText) then
          raise EArgumentException.Create('Generated state is invalid: ' + ErrorText);
        Exit;
      end;

      PrimaryIndex := BodyIndexById[UInt64(AScenario.CentralStarId)];
      IsPlaced[PrimaryIndex] := True;

      // Planets and independent small bodies orbit the central star.
      for I := 0 to AScenario.BodyCount - 1 do
      begin
        Body := AScenario.Bodies[I];
        if Body.Kind = bkStar then
          Continue;
        if Body.Kind = bkNaturalSatellite then
          Continue;

        BuildRelativeOrbit(Body.Orbit, Result.MassSolar[PrimaryIndex],
          Result.MassSolar[I], RelativePosition, RelativeVelocity);
        AddRelativeState(Result, I, PrimaryIndex,
          RelativePosition, RelativeVelocity);
        IsPlaced[I] := True;
      end;

      // Satellites are placed relative to their parent planet. A separate
      // pass makes the result independent of scenario list ordering.
      PendingCount := 0;
      for I := 0 to AScenario.BodyCount - 1 do
        if AScenario.Bodies[I].Kind = bkNaturalSatellite then
          Inc(PendingCount);

      Pass := 0;
      while PendingCount > 0 do
      begin
        Inc(Pass);
        if Pass > AScenario.BodyCount then
          raise EArgumentException.Create(
            'The scenario contains an unresolved satellite hierarchy.');

        PendingCount := 0;
        for I := 0 to AScenario.BodyCount - 1 do
        begin
          Body := AScenario.Bodies[I];
          if (Body.Kind <> bkNaturalSatellite) or IsPlaced[I] then
            Continue;

          Primary := AScenario.FindBody(Body.ParentBodyId);
          if (Primary = nil) or
             not BodyIndexById.TryGetValue(UInt64(Primary.Id), PrimaryIndex) then
            raise EArgumentException.Create(
              'A satellite parent cannot be resolved.');
          if not IsPlaced[PrimaryIndex] then
          begin
            Inc(PendingCount);
            Continue;
          end;

          BuildRelativeOrbit(Body.Orbit, Result.MassSolar[PrimaryIndex],
            Result.MassSolar[I], RelativePosition, RelativeVelocity);
          AddRelativeState(Result, I, PrimaryIndex,
            RelativePosition, RelativeVelocity);
          IsPlaced[I] := True;
        end;

        if (PendingCount > 0) and (Pass >= AScenario.BodyCount) then
          raise EArgumentException.Create(
            'The scenario contains an unresolved satellite hierarchy.');
      end;

      ShiftToBarycentricFrame(Result);
      for I := 0 to Result.BodyCount - 1 do
      begin
        RequireFinite(Result.PositionXAU[I], 'Generated position X is not finite.');
        RequireFinite(Result.PositionYAU[I], 'Generated position Y is not finite.');
        RequireFinite(Result.PositionZAU[I], 'Generated position Z is not finite.');
        RequireFinite(Result.VelocityXAUPerDay[I], 'Generated velocity X is not finite.');
        RequireFinite(Result.VelocityYAUPerDay[I], 'Generated velocity Y is not finite.');
        RequireFinite(Result.VelocityZAUPerDay[I], 'Generated velocity Z is not finite.');
      end;
    finally
      BodyIndexById.Free;
    end;

    if not Result.Validate(ErrorText) then
      raise EArgumentException.Create('Generated state is invalid: ' + ErrorText);
  except
    Result.Free;
    raise;
  end;
end;

end.
