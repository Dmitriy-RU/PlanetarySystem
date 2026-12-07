unit PlanetarySystem.Simulation.InitialStateTests;

interface

procedure RunInitialStateBuilderTests;

implementation

uses
  System.SysUtils,
  System.Math,
  System.JSON,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Scenario,
  PlanetarySystem.Simulation.InitialState;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if IsNan(AActual) or IsInfinite(AActual) or
     (Abs(AActual - AExpected) > ATolerance) then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

function FindBodyIndex(const AState: TSystemState;
  const ABodyId: TBodyId): Integer;
var
  I: Integer;
begin
  for I := 0 to AState.BodyCount - 1 do
    if AState.BodyInfo[I].Id = ABodyId then
      Exit(I);
  raise Exception.CreateFmt('Body ID %u was not found in generated state.',
    [UInt64(ABodyId)]);
end;

procedure SetCircularOrbit(const ABody: TScenarioBody;
  const ARadiusAU: Double);
var
  Orbit: TScenarioOrbitDefinition;
begin
  Orbit := ABody.Orbit;
  Orbit.Mode := somKeplerianElements;
  Orbit.SizeMode := osmSemiMajorAxis;
  Orbit.SemiMajorAxisAU := ARadiusAU;
  Orbit.Eccentricity := 0.0;
  Orbit.InclinationRad := 0.0;
  Orbit.ArgumentPeriapsisRad := 0.0;
  Orbit.TrueAnomalyRad := 0.0;
  ABody.Orbit := Orbit;
end;

function CreateSatelliteScenario(out APlanetId,
  ASatelliteId: TBodyId): TScenario;
var
  Planet, Satellite: TScenarioBody;
begin
  Result := TScenario.Create;
  try
    Result.AddCentralStar('Test star', 1.0, 0.01);
    Planet := Result.AddBody('Test planet', bkPlanet, 1.0E-3, 1.0E-4);
    SetCircularOrbit(Planet, 1.0);
    Satellite := Result.AddSatellite(Planet.Id, 'Test satellite',
      1.0E-6, 1.0E-5);
    SetCircularOrbit(Satellite, 0.01);
    APlanetId := Planet.Id;
    ASatelliteId := Satellite.Id;
  except
    Result.Free;
    raise;
  end;
end;

function CreateMultiBodyScenario: TScenario;
var
  PlanetA, PlanetB, SatelliteA, SatelliteB: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
begin
  Result := TScenario.Create;
  try
    Result.AddCentralStar('Test star', 1.0, 0.01);

    PlanetA := Result.AddBody('Planet A', bkPlanet, 1.0E-3, 1.0E-4);
    SetCircularOrbit(PlanetA, 1.0);
    Orbit := PlanetA.Orbit;
    Orbit.InclinationRad := 0.2;
    PlanetA.Orbit := Orbit;

    SatelliteA := Result.AddSatellite(PlanetA.Id, 'Satellite A',
      1.0E-6, 1.0E-5);
    SetCircularOrbit(SatelliteA, 0.01);
    Orbit := SatelliteA.Orbit;
    Orbit.InclinationRad := 0.3;
    SatelliteA.Orbit := Orbit;

    PlanetB := Result.AddBody('Planet B', bkPlanet, 5.0E-4, 8.0E-5);
    SetCircularOrbit(PlanetB, 1.7);
    Orbit := PlanetB.Orbit;
    Orbit.InclinationRad := 0.5;
    Orbit.TrueAnomalyRad := 0.8;
    PlanetB.Orbit := Orbit;

    SatelliteB := Result.AddSatellite(PlanetB.Id, 'Satellite B',
      2.0E-6, 8.0E-6);
    SetCircularOrbit(SatelliteB, 0.02);
    Orbit := SatelliteB.Orbit;
    Orbit.InclinationRad := 0.7;
    Orbit.ArgumentPeriapsisRad := 0.4;
    SatelliteB.Orbit := Orbit;
  except
    Result.Free;
    raise;
  end;
end;

procedure TestGeneratedStateHasZeroBarycenter;
var
  Scenario: TScenario;
  State: TSystemState;
  TotalMass, CenterX, CenterY, CenterZ: Double;
  I: Integer;
begin
  Scenario := CreateMultiBodyScenario;
  try
    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      TotalMass := 0.0;
      CenterX := 0.0;
      CenterY := 0.0;
      CenterZ := 0.0;
      for I := 0 to State.BodyCount - 1 do
      begin
        TotalMass := TotalMass + State.MassSolar[I];
        CenterX := CenterX + State.MassSolar[I] * State.PositionXAU[I];
        CenterY := CenterY + State.MassSolar[I] * State.PositionYAU[I];
        CenterZ := CenterZ + State.MassSolar[I] * State.PositionZAU[I];
      end;

      CheckNear(CenterX / TotalMass, 0.0, 1.0E-14,
        'Generated state X center of mass is not at the origin.');
      CheckNear(CenterY / TotalMass, 0.0, 1.0E-14,
        'Generated state Y center of mass is not at the origin.');
      CheckNear(CenterZ / TotalMass, 0.0, 1.0E-14,
        'Generated state Z center of mass is not at the origin.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestGeneratedStateHasZeroTotalMomentum;
var
  Scenario: TScenario;
  State: TSystemState;
  TotalMass, MomentumX, MomentumY, MomentumZ: Double;
  I: Integer;
begin
  Scenario := CreateMultiBodyScenario;
  try
    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      TotalMass := 0.0;
      MomentumX := 0.0;
      MomentumY := 0.0;
      MomentumZ := 0.0;
      for I := 0 to State.BodyCount - 1 do
      begin
        TotalMass := TotalMass + State.MassSolar[I];
        MomentumX := MomentumX +
          State.MassSolar[I] * State.VelocityXAUPerDay[I];
        MomentumY := MomentumY +
          State.MassSolar[I] * State.VelocityYAUPerDay[I];
        MomentumZ := MomentumZ +
          State.MassSolar[I] * State.VelocityZAUPerDay[I];
      end;

      CheckNear(MomentumX / TotalMass, 0.0, 1.0E-14,
        'Generated state X total momentum is not zero.');
      CheckNear(MomentumY / TotalMass, 0.0, 1.0E-14,
        'Generated state Y total momentum is not zero.');
      CheckNear(MomentumZ / TotalMass, 0.0, 1.0E-14,
        'Generated state Z total momentum is not zero.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure GetRelativeVelocity(const AState: TSystemState;
  const APrimaryIndex, ABodyIndex: Integer; out AVX, AVY, AVZ: Double);
begin
  AVX := AState.VelocityXAUPerDay[ABodyIndex] -
    AState.VelocityXAUPerDay[APrimaryIndex];
  AVY := AState.VelocityYAUPerDay[ABodyIndex] -
    AState.VelocityYAUPerDay[APrimaryIndex];
  AVZ := AState.VelocityZAUPerDay[ABodyIndex] -
    AState.VelocityZAUPerDay[APrimaryIndex];
end;

procedure TestCircularSatelliteSpeed;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  VX, VY, VZ, ActualSpeed, ExpectedSpeed, Mu: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      Mu := GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar);
      ExpectedSpeed := Sqrt(Mu / 0.01);
      ActualSpeed := Sqrt(Sqr(VX) + Sqr(VY) + Sqr(VZ));
      CheckNear(ActualSpeed, ExpectedSpeed, 1.0E-12,
        'Circular satellite speed does not match the two-body circular speed.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestEllipticalSatelliteVisVivaSpeed;
const
  SemiMajorAxisAU = 0.02;
  Eccentricity = 0.4;
  TrueAnomalyRad = 0.7;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  Orbit: TScenarioOrbitDefinition;
  VX, VY, VZ, ActualSpeed, ExpectedSpeed, Mu, RadiusAU: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    Orbit := Scenario.FindBody(SatelliteId).Orbit;
    Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
    Orbit.Eccentricity := Eccentricity;
    Orbit.TrueAnomalyRad := TrueAnomalyRad;
    Scenario.FindBody(SatelliteId).Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      Mu := GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar);
      RadiusAU := SemiMajorAxisAU * (1.0 - Sqr(Eccentricity)) /
        (1.0 + Eccentricity * Cos(TrueAnomalyRad));
      ExpectedSpeed := Sqrt(Mu * (2.0 / RadiusAU -
        1.0 / SemiMajorAxisAU));
      ActualSpeed := Sqrt(Sqr(VX) + Sqr(VY) + Sqr(VZ));
      CheckNear(ActualSpeed, ExpectedSpeed, 1.0E-12,
        'Elliptical satellite speed does not match the vis-viva equation.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestInclinedSatelliteVelocityComponents;
const
  InclinationRad = Pi / 3.0;
  SemiMajorAxisAU = 0.02;
  Eccentricity = 0.25;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  Orbit: TScenarioOrbitDefinition;
  VX, VY, VZ, ExpectedTangentialSpeed, Mu, P: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    Orbit := Scenario.FindBody(SatelliteId).Orbit;
    Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
    Orbit.Eccentricity := Eccentricity;
    Orbit.InclinationRad := InclinationRad;
    Orbit.ArgumentPeriapsisRad := 0.0;
    Orbit.TrueAnomalyRad := 0.0;
    Scenario.FindBody(SatelliteId).Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      Mu := GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar);
      P := SemiMajorAxisAU * (1.0 - Sqr(Eccentricity));
      ExpectedTangentialSpeed := Sqrt(Mu / P) * (1.0 + Eccentricity);

      CheckNear(VX, 0.0, 1.0E-12,
        'Inclined periapsis velocity must have no radial X component.');
      CheckNear(VY, ExpectedTangentialSpeed * Cos(InclinationRad), 1.0E-12,
        'Inclined velocity Y component is incorrect.');
      CheckNear(VZ, ExpectedTangentialSpeed * Sin(InclinationRad), 1.0E-12,
        'Inclined velocity Z component is incorrect.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestSatelliteVelocityIsRelativeToMovingParent;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  VX, VY, VZ, ExpectedSpeed, Mu: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      Mu := GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar);
      ExpectedSpeed := Sqrt(Mu / 0.01);

      CheckNear(VX, 0.0, 1.0E-12,
        'Circular satellite velocity has an unexpected radial component.');
      CheckNear(VY, ExpectedSpeed, 1.0E-12,
        'Satellite velocity does not include the parent body velocity correctly.');
      CheckNear(VZ, 0.0, 1.0E-12,
        'Circular satellite velocity has an unexpected Z component.');
      if Abs(State.VelocityYAUPerDay[PlanetIndex]) <= 1.0E-12 then
        raise Exception.Create(
          'The parent velocity should be non-zero in the barycentric frame.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;


procedure TestArgumentPeriapsisAndInclinationTransform;
const
  SemiMajorAxisAU = 0.02;
  Eccentricity = 0.25;
  InclinationRad = 0.4;
  ArgumentPeriapsisRad = 0.6;
  TrueAnomalyRad = 0.7;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  Orbit: TScenarioOrbitDefinition;
  R, P, SpeedScale, X0, Y0, VX0, VY0: Double;
  ExpectedX, ExpectedY, ExpectedZ: Double;
  ExpectedVX, ExpectedVY, ExpectedVZ: Double;
  Cw, Sw, Ci, Si: Double;
  VX, VY, VZ: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    Orbit := Scenario.FindBody(SatelliteId).Orbit;
    Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
    Orbit.Eccentricity := Eccentricity;
    Orbit.InclinationRad := InclinationRad;
    Orbit.ArgumentPeriapsisRad := ArgumentPeriapsisRad;
    Orbit.TrueAnomalyRad := TrueAnomalyRad;
    Scenario.FindBody(SatelliteId).Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      R := SemiMajorAxisAU * (1.0 - Sqr(Eccentricity)) /
        (1.0 + Eccentricity * Cos(TrueAnomalyRad));
      P := SemiMajorAxisAU * (1.0 - Sqr(Eccentricity));
      SpeedScale := Sqrt(
        GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar) / P);

      X0 := R * Cos(TrueAnomalyRad);
      Y0 := R * Sin(TrueAnomalyRad);
      VX0 := -SpeedScale * Sin(TrueAnomalyRad);
      VY0 := SpeedScale * (Eccentricity + Cos(TrueAnomalyRad));

      Cw := Cos(ArgumentPeriapsisRad);
      Sw := Sin(ArgumentPeriapsisRad);
      Ci := Cos(InclinationRad);
      Si := Sin(InclinationRad);

      ExpectedX := X0 * Cw - Y0 * Sw;
      ExpectedY := (X0 * Sw + Y0 * Cw) * Ci;
      ExpectedZ := (X0 * Sw + Y0 * Cw) * Si;
      ExpectedVX := VX0 * Cw - VY0 * Sw;
      ExpectedVY := (VX0 * Sw + VY0 * Cw) * Ci;
      ExpectedVZ := (VX0 * Sw + VY0 * Cw) * Si;

      CheckNear(State.PositionXAU[SatelliteIndex] -
        State.PositionXAU[PlanetIndex], ExpectedX, 1.0E-12,
        'Argument of periapsis produced an incorrect relative X position.');
      CheckNear(State.PositionYAU[SatelliteIndex] -
        State.PositionYAU[PlanetIndex], ExpectedY, 1.0E-12,
        'Inclination/argument of periapsis produced an incorrect relative Y position.');
      CheckNear(State.PositionZAU[SatelliteIndex] -
        State.PositionZAU[PlanetIndex], ExpectedZ, 1.0E-12,
        'Inclination/argument of periapsis produced an incorrect relative Z position.');

      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);
      CheckNear(VX, ExpectedVX, 1.0E-12,
        'Argument of periapsis produced an incorrect relative X velocity.');
      CheckNear(VY, ExpectedVY, 1.0E-12,
        'Inclination/argument of periapsis produced an incorrect relative Y velocity.');
      CheckNear(VZ, ExpectedVZ, 1.0E-12,
        'Inclination/argument of periapsis produced an incorrect relative Z velocity.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure CheckConicTurningPoint(const ATrueAnomalyRad, AExpectedRadiusAU: Double;
  const ASemiMajorAxisAU, AEccentricity: Double;
  const ADescription: string);
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  Orbit: TScenarioOrbitDefinition;
  DX, DY, DZ, VX, VY, VZ: Double;
  ActualRadius, ActualSpeed, ExpectedSpeed, Mu, RadialVelocity: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    Orbit := Scenario.FindBody(SatelliteId).Orbit;
    Orbit.SemiMajorAxisAU := ASemiMajorAxisAU;
    Orbit.Eccentricity := AEccentricity;
    Orbit.InclinationRad := 0.0;
    Orbit.ArgumentPeriapsisRad := 0.0;
    Orbit.TrueAnomalyRad := ATrueAnomalyRad;
    Scenario.FindBody(SatelliteId).Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      DX := State.PositionXAU[SatelliteIndex] -
        State.PositionXAU[PlanetIndex];
      DY := State.PositionYAU[SatelliteIndex] -
        State.PositionYAU[PlanetIndex];
      DZ := State.PositionZAU[SatelliteIndex] -
        State.PositionZAU[PlanetIndex];
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      ActualRadius := Sqrt(Sqr(DX) + Sqr(DY) + Sqr(DZ));
      ActualSpeed := Sqrt(Sqr(VX) + Sqr(VY) + Sqr(VZ));
      Mu := GravitationalConstantAU3PerSolarMassDay2 *
        (Scenario.FindBody(PlanetId).MassSolar +
         Scenario.FindBody(SatelliteId).MassSolar);
      ExpectedSpeed := Sqrt(Mu *
        (2.0 / AExpectedRadiusAU - 1.0 / ASemiMajorAxisAU));
      RadialVelocity := (DX * VX + DY * VY + DZ * VZ) / ActualRadius;

      CheckNear(ActualRadius, AExpectedRadiusAU, 1.0E-12,
        ADescription + ' radius is incorrect.');
      CheckNear(RadialVelocity, 0.0, 1.0E-12,
        ADescription + ' radial velocity must be zero.');
      CheckNear(ActualSpeed, ExpectedSpeed, 1.0E-12,
        ADescription + ' speed does not match the vis-viva equation.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestPeriapsisAndApoapsisState;
const
  SemiMajorAxisAU = 0.02;
  Eccentricity = 0.4;
begin
  CheckConicTurningPoint(0.0,
    SemiMajorAxisAU * (1.0 - Eccentricity),
    SemiMajorAxisAU, Eccentricity, 'Periapsis');
  CheckConicTurningPoint(Pi,
    SemiMajorAxisAU * (1.0 + Eccentricity),
    SemiMajorAxisAU, Eccentricity, 'Apoapsis');
end;

procedure TestInitialVelocityOrbitParameters;
const
  InitialRadiusAU = 0.03;
  InitialSpeedAUPerDay = 0.002;
  DirectionAngleDeg = 30.0;
  InclinationRad = 0.4;
var
  Scenario: TScenario;
  State: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  PlanetIndex, SatelliteIndex: Integer;
  Orbit: TScenarioOrbitDefinition;
  DX, DY, DZ, VX, VY, VZ: Double;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    Orbit := Scenario.FindBody(SatelliteId).Orbit;
    Orbit.Mode := somInitialVelocity;
    Orbit.InitialRadiusAU := InitialRadiusAU;
    Orbit.InitialSpeedAUPerDay := InitialSpeedAUPerDay;
    Orbit.DirectionAngleDeg := DirectionAngleDeg;
    Orbit.InclinationRad := InclinationRad;
    Orbit.Prograde := False;
    Scenario.FindBody(SatelliteId).Orbit := Orbit;

    State := TScenarioInitialStateBuilder.Build(Scenario);
    try
      PlanetIndex := FindBodyIndex(State, PlanetId);
      SatelliteIndex := FindBodyIndex(State, SatelliteId);
      DX := State.PositionXAU[SatelliteIndex] -
        State.PositionXAU[PlanetIndex];
      DY := State.PositionYAU[SatelliteIndex] -
        State.PositionYAU[PlanetIndex];
      DZ := State.PositionZAU[SatelliteIndex] -
        State.PositionZAU[PlanetIndex];
      GetRelativeVelocity(State, PlanetIndex, SatelliteIndex, VX, VY, VZ);

      CheckNear(Sqrt(Sqr(DX) + Sqr(DY) + Sqr(DZ)),
        InitialRadiusAU, 1.0E-12,
        'Initial-velocity mode produced an incorrect initial radius.');
      CheckNear(VX, InitialSpeedAUPerDay * Cos(DegToRad(DirectionAngleDeg)),
        1.0E-12, 'Initial-velocity radial component is incorrect.');
      CheckNear(VY, -InitialSpeedAUPerDay *
        Sin(DegToRad(DirectionAngleDeg)) * Cos(InclinationRad),
        1.0E-12, 'Retrograde tangential Y component is incorrect.');
      CheckNear(VZ, -InitialSpeedAUPerDay *
        Sin(DegToRad(DirectionAngleDeg)) * Sin(InclinationRad),
        1.0E-12, 'Retrograde tangential Z component is incorrect.');
    finally
      State.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

procedure TestSatelliteParentMayAppearLaterInScenario;
var
  Scenario, ReorderedScenario: TScenario;
  OriginalState, ReorderedState: TSystemState;
  Root: TJSONObject;
  Bodies, ReorderedBodies: TJSONArray;
  Pair: TJSONPair;
  I, OriginalIndex, ReorderedIndex: Integer;
  BodyValue: TJSONValue;
begin
  Scenario := CreateMultiBodyScenario;
  try
    OriginalState := TScenarioInitialStateBuilder.Build(Scenario);
    try
      Root := TJSONObject.ParseJSONValue(Scenario.ToJSON) as TJSONObject;
      try
        Bodies := Root.GetValue('Bodies') as TJSONArray;
        ReorderedBodies := TJSONArray.Create;
        try
          // Reverse the full body list: both satellites now precede their
          // parent planets, and the central star is no longer the first item.
          for I := Bodies.Count - 1 downto 0 do
          begin
            BodyValue := TJSONObject.ParseJSONValue(Bodies.Items[I].ToJSON);
            ReorderedBodies.AddElement(BodyValue);
          end;

          Pair := Root.RemovePair('Bodies');
          Pair.Free;
          Root.AddPair('Bodies', ReorderedBodies);
          ReorderedBodies := nil;

          ReorderedScenario := TScenario.FromJSON(Root.ToJSON);
        finally
          ReorderedBodies.Free;
        end;
      finally
        Root.Free;
      end;

      try
        ReorderedState := TScenarioInitialStateBuilder.Build(ReorderedScenario);
        try
          for I := 0 to OriginalState.BodyCount - 1 do
          begin
            OriginalIndex := FindBodyIndex(OriginalState,
              OriginalState.BodyInfo[I].Id);
            ReorderedIndex := FindBodyIndex(ReorderedState,
              OriginalState.BodyInfo[I].Id);

            CheckNear(ReorderedState.PositionXAU[ReorderedIndex],
              OriginalState.PositionXAU[OriginalIndex], 1.0E-12,
              'Body X position depends on scenario object ordering.');
            CheckNear(ReorderedState.PositionYAU[ReorderedIndex],
              OriginalState.PositionYAU[OriginalIndex], 1.0E-12,
              'Body Y position depends on scenario object ordering.');
            CheckNear(ReorderedState.PositionZAU[ReorderedIndex],
              OriginalState.PositionZAU[OriginalIndex], 1.0E-12,
              'Body Z position depends on scenario object ordering.');
            CheckNear(ReorderedState.VelocityXAUPerDay[ReorderedIndex],
              OriginalState.VelocityXAUPerDay[OriginalIndex], 1.0E-12,
              'Body X velocity depends on scenario object ordering.');
            CheckNear(ReorderedState.VelocityYAUPerDay[ReorderedIndex],
              OriginalState.VelocityYAUPerDay[OriginalIndex], 1.0E-12,
              'Body Y velocity depends on scenario object ordering.');
            CheckNear(ReorderedState.VelocityZAUPerDay[ReorderedIndex],
              OriginalState.VelocityZAUPerDay[OriginalIndex], 1.0E-12,
              'Body Z velocity depends on scenario object ordering.');
          end;
        finally
          ReorderedState.Free;
        end;
      finally
        ReorderedScenario.Free;
      end;
    finally
      OriginalState.Free;
    end;
  finally
    Scenario.Free;
  end;
end;

type
  TInitialStateTestProc = procedure;

procedure RunInitialStateTest(const AName: string;
  ATest: TInitialStateTestProc; var AFailures: string);
begin
  Write('[RUN ] Initial state: ', AName, ' ... ');
  try
    ATest;
    Writeln('PASS');
  except
    on E: Exception do
    begin
      Writeln('FAIL');
      Writeln('       ', E.ClassName, ': ', E.Message);
      if AFailures <> '' then
        AFailures := AFailures + sLineBreak;
      AFailures := AFailures + AName + ': ' + E.ClassName + ': ' + E.Message;
    end;
  end;
end;

procedure RunInitialStateBuilderTests;
var
  Failures: string;
begin
  Failures := '';
  RunInitialStateTest('Circular satellite speed',
    TestCircularSatelliteSpeed, Failures);
  RunInitialStateTest('Elliptical satellite vis-viva speed',
    TestEllipticalSatelliteVisVivaSpeed, Failures);
  RunInitialStateTest('Inclined satellite velocity components',
    TestInclinedSatelliteVelocityComponents, Failures);
  RunInitialStateTest('Satellite velocity relative to moving parent',
    TestSatelliteVelocityIsRelativeToMovingParent, Failures);
  RunInitialStateTest('Argument of periapsis and inclination transform',
    TestArgumentPeriapsisAndInclinationTransform, Failures);
  RunInitialStateTest('Periapsis and apoapsis state',
    TestPeriapsisAndApoapsisState, Failures);
  RunInitialStateTest('Initial-velocity orbit parameters',
    TestInitialVelocityOrbitParameters, Failures);
  RunInitialStateTest('Satellite parent ordering',
    TestSatelliteParentMayAppearLaterInScenario, Failures);
  RunInitialStateTest('Generated state barycenter',
    TestGeneratedStateHasZeroBarycenter, Failures);
  RunInitialStateTest('Generated state total momentum',
    TestGeneratedStateHasZeroTotalMomentum, Failures);

  if Failures <> '' then
    raise Exception.Create('Initial-state test failures:' + sLineBreak +
      Failures);
end;

end.
