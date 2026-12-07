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
  Star, Planet, Satellite: TScenarioBody;
begin
  Result := TScenario.Create;
  try
    Star := Result.AddCentralStar('Test star', 1.0, 0.01);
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

procedure TestSatelliteParentMayAppearLaterInScenario;
var
  Scenario, ReorderedScenario: TScenario;
  OriginalState, ReorderedState: TSystemState;
  PlanetId, SatelliteId: TBodyId;
  Root: TJSONObject;
  Bodies, ReorderedBodies: TJSONArray;
  Pair: TJSONPair;
  I, OriginalIndex, ReorderedIndex: Integer;
  BodyValue: TJSONValue;
begin
  Scenario := CreateSatelliteScenario(PlanetId, SatelliteId);
  try
    OriginalState := TScenarioInitialStateBuilder.Build(Scenario);
    try
      Root := TJSONObject.ParseJSONValue(Scenario.ToJSON) as TJSONObject;
      try
        Bodies := Root.GetValue('Bodies') as TJSONArray;
        ReorderedBodies := TJSONArray.Create;
        try
          // Put the satellite before its parent to exercise the builder's
          // deferred-placement pass using a valid serialized scenario.
          BodyValue := TJSONObject.ParseJSONValue(Bodies.Items[2].ToJSON);
          ReorderedBodies.AddElement(BodyValue);
          BodyValue := TJSONObject.ParseJSONValue(Bodies.Items[0].ToJSON);
          ReorderedBodies.AddElement(BodyValue);
          BodyValue := TJSONObject.ParseJSONValue(Bodies.Items[1].ToJSON);
          ReorderedBodies.AddElement(BodyValue);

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

procedure RunInitialStateBuilderTests;
begin
  TestCircularSatelliteSpeed;
  TestEllipticalSatelliteVisVivaSpeed;
  TestInclinedSatelliteVelocityComponents;
  TestSatelliteVelocityIsRelativeToMovingParent;
  TestSatelliteParentMayAppearLaterInScenario;
end;

end.
