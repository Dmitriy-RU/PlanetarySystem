unit PlanetarySystem.Simulation.Scenario;

interface

uses
  System.Generics.Collections,
  PlanetarySystem.Core.Types;

type
  TScenarioObjectId = type UInt64;

  TScenarioGroupKind = (
    sgPlanets,
    sgManual,
    sgAsteroidBelt
  );

  TScenarioOrbitMode = (
    somKeplerianElements,
    somInitialVelocity
  );

  TScenarioOrbitSizeMode = (
    osmSemiMajorAxis,
    osmPeriod,
    osmPeriapsis,
    osmApoapsis,
    osmPeriapsisAndApoapsis
  );

  TScenarioOrbitDefinition = record
    Mode: TScenarioOrbitMode;
    SizeMode: TScenarioOrbitSizeMode;
    SemiMajorAxisAU: Double;
    PeriodDays: Double;
    PeriapsisAU: Double;
    ApoapsisAU: Double;
    Eccentricity: Double;
    InclinationRad: Double;
    ArgumentPeriapsisRad: Double;
    TrueAnomalyRad: Double;
    InitialRadiusAU: Double;
    InitialSpeedAUPerDay: Double;
    DirectionAngleDeg: Double;
    Prograde: Boolean;
  end;

  TScenarioBody = class
  private
    FId: TBodyId;
    FName: string;
    FKind: TBodyKind;
    FMassSolar: Double;
    FPhysicalRadiusAU: Double;
    FGroupId: TScenarioObjectId;
    FParentBodyId: TBodyId;
    FOrbit: TScenarioOrbitDefinition;
  public
    property Id: TBodyId read FId;
    property Name: string read FName write FName;
    property Kind: TBodyKind read FKind;
    property MassSolar: Double read FMassSolar write FMassSolar;
    property PhysicalRadiusAU: Double read FPhysicalRadiusAU write FPhysicalRadiusAU;
    property GroupId: TScenarioObjectId read FGroupId write FGroupId;
    property ParentBodyId: TBodyId read FParentBodyId;
    property Orbit: TScenarioOrbitDefinition read FOrbit write FOrbit;
  end;

  TScenarioGroup = class
  private
    FId: TScenarioObjectId;
    FName: string;
    FKind: TScenarioGroupKind;
  public
    property Id: TScenarioObjectId read FId;
    property Name: string read FName write FName;
    property Kind: TScenarioGroupKind read FKind;
  end;

  // Logical scenario data. It is deliberately separate from TSystemState:
  // the physics engine receives only generated physical bodies and state.
  TScenario = class
  private
    FVersion: Integer;
    FNotes: string;
    FNextObjectId: UInt64;
    FCentralStarId: TBodyId;
    FBodies: TObjectList<TScenarioBody>;
    FGroups: TObjectList<TScenarioGroup>;
    function AllocateObjectId: UInt64;
    function GetBodyCount: Integer;
    function GetGroupCount: Integer;
    function GetBody(const AIndex: Integer): TScenarioBody;
    function GetGroup(const AIndex: Integer): TScenarioGroup;
  public
    constructor Create;
    destructor Destroy; override;

    function AddCentralStar(const AName: string; const AMassSolar,
      APhysicalRadiusAU: Double): TScenarioBody;
    function AddBody(const AName: string; const AKind: TBodyKind;
      const AMassSolar, APhysicalRadiusAU: Double;
      const AGroupId: TScenarioObjectId = 0): TScenarioBody;
    function AddSatellite(const AParentBodyId: TBodyId; const AName: string;
      const AMassSolar, APhysicalRadiusAU: Double): TScenarioBody;
    function AddGroup(const AName: string;
      const AKind: TScenarioGroupKind = sgManual): TScenarioGroup;

    function FindBody(const AId: TBodyId): TScenarioBody;
    function FindGroup(const AId: TScenarioObjectId): TScenarioGroup;
    function Validate(out AError: string): Boolean;

    property Version: Integer read FVersion;
    property Notes: string read FNotes write FNotes;
    property CentralStarId: TBodyId read FCentralStarId;
    property BodyCount: Integer read GetBodyCount;
    property GroupCount: Integer read GetGroupCount;
    property Bodies[AIndex: Integer]: TScenarioBody read GetBody;
    property Groups[AIndex: Integer]: TScenarioGroup read GetGroup;
  end;

implementation

uses
  System.SysUtils,
  System.Math;

function DefaultOrbitDefinition: TScenarioOrbitDefinition;
begin
  Result := Default(TScenarioOrbitDefinition);
  Result.Mode := somKeplerianElements;
  Result.SizeMode := osmSemiMajorAxis;
  Result.SemiMajorAxisAU := 1.0;
  Result.Eccentricity := 0.0;
  Result.Prograde := True;
  Result.InitialRadiusAU := 1.0;
  Result.InitialSpeedAUPerDay := 0.01720209895;
  Result.DirectionAngleDeg := 90.0;
end;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

constructor TScenario.Create;
var
  PlanetsGroup: TScenarioGroup;
begin
  inherited Create;
  FVersion := 1;
  FNextObjectId := 1;
  FBodies := TObjectList<TScenarioBody>.Create(True);
  FGroups := TObjectList<TScenarioGroup>.Create(True);

  PlanetsGroup := TScenarioGroup.Create;
  PlanetsGroup.FId := AllocateObjectId;
  PlanetsGroup.FName := 'Планеты';
  PlanetsGroup.FKind := sgPlanets;
  FGroups.Add(PlanetsGroup);
end;

destructor TScenario.Destroy;
begin
  FGroups.Free;
  FBodies.Free;
  inherited;
end;

function TScenario.AllocateObjectId: UInt64;
begin
  if FNextObjectId = High(UInt64) then
    raise ERangeError.Create('Scenario object ID space is exhausted.');
  Result := FNextObjectId;
  Inc(FNextObjectId);
end;

function TScenario.GetBodyCount: Integer;
begin
  Result := FBodies.Count;
end;

function TScenario.GetGroupCount: Integer;
begin
  Result := FGroups.Count;
end;

function TScenario.GetBody(const AIndex: Integer): TScenarioBody;
begin
  Result := FBodies[AIndex];
end;

function TScenario.GetGroup(const AIndex: Integer): TScenarioGroup;
begin
  Result := FGroups[AIndex];
end;

function TScenario.FindBody(const AId: TBodyId): TScenarioBody;
var
  Body: TScenarioBody;
begin
  for Body in FBodies do
    if Body.Id = AId then
      Exit(Body);
  Result := nil;
end;

function TScenario.FindGroup(
  const AId: TScenarioObjectId): TScenarioGroup;
var
  Group: TScenarioGroup;
begin
  for Group in FGroups do
    if Group.Id = AId then
      Exit(Group);
  Result := nil;
end;

function TScenario.AddCentralStar(const AName: string;
  const AMassSolar, APhysicalRadiusAU: Double): TScenarioBody;
begin
  if FCentralStarId <> 0 then
    raise EInvalidOperation.Create('The scenario already has a central star.');
  if Trim(AName) = '' then
    raise EArgumentException.Create('A central star name is required.');
  if not IsFiniteValue(AMassSolar) or (AMassSolar <= 0.0) then
    raise EArgumentOutOfRangeException.Create('AMassSolar');
  if not IsFiniteValue(APhysicalRadiusAU) or (APhysicalRadiusAU <= 0.0) then
    raise EArgumentOutOfRangeException.Create('APhysicalRadiusAU');

  Result := TScenarioBody.Create;
  Result.FId := TBodyId(AllocateObjectId);
  Result.FName := AName;
  Result.FKind := bkStar;
  Result.FMassSolar := AMassSolar;
  Result.FPhysicalRadiusAU := APhysicalRadiusAU;
  Result.FOrbit := DefaultOrbitDefinition;
  FBodies.Add(Result);
  FCentralStarId := Result.Id;
end;

function TScenario.AddBody(const AName: string; const AKind: TBodyKind;
  const AMassSolar, APhysicalRadiusAU: Double;
  const AGroupId: TScenarioObjectId): TScenarioBody;
var
  GroupId: TScenarioObjectId;
begin
  if AKind in [bkStar, bkNaturalSatellite] then
    raise EArgumentException.Create(
      'Use AddCentralStar or AddSatellite for this body kind.');
  if Trim(AName) = '' then
    raise EArgumentException.Create('A body name is required.');
  if not IsFiniteValue(AMassSolar) or (AMassSolar <= 0.0) then
    raise EArgumentOutOfRangeException.Create('AMassSolar');
  if not IsFiniteValue(APhysicalRadiusAU) or (APhysicalRadiusAU <= 0.0) then
    raise EArgumentOutOfRangeException.Create('APhysicalRadiusAU');

  GroupId := AGroupId;
  if (GroupId = 0) and (AKind = bkPlanet) then
    GroupId := FGroups[0].Id;
  if (GroupId <> 0) and (FindGroup(GroupId) = nil) then
    raise EArgumentException.Create('The specified scenario group does not exist.');

  Result := TScenarioBody.Create;
  Result.FId := TBodyId(AllocateObjectId);
  Result.FName := AName;
  Result.FKind := AKind;
  Result.FMassSolar := AMassSolar;
  Result.FPhysicalRadiusAU := APhysicalRadiusAU;
  Result.FGroupId := GroupId;
  Result.FOrbit := DefaultOrbitDefinition;
  FBodies.Add(Result);
end;

function TScenario.AddSatellite(const AParentBodyId: TBodyId;
  const AName: string; const AMassSolar, APhysicalRadiusAU: Double)
  : TScenarioBody;
var
  ParentBody: TScenarioBody;
begin
  ParentBody := FindBody(AParentBodyId);
  if ParentBody = nil then
    raise EArgumentException.Create('The satellite parent does not exist.');
  if ParentBody.Kind <> bkPlanet then
    raise EArgumentException.Create(
      'Only a planet can have natural satellites in this version.');
  if Trim(AName) = '' then
    raise EArgumentException.Create('A satellite name is required.');
  if not IsFiniteValue(AMassSolar) or (AMassSolar <= 0.0) then
    raise EArgumentOutOfRangeException.Create('AMassSolar');
  if not IsFiniteValue(APhysicalRadiusAU) or (APhysicalRadiusAU <= 0.0) then
    raise EArgumentOutOfRangeException.Create('APhysicalRadiusAU');

  Result := TScenarioBody.Create;
  Result.FId := TBodyId(AllocateObjectId);
  Result.FName := AName;
  Result.FKind := bkNaturalSatellite;
  Result.FMassSolar := AMassSolar;
  Result.FPhysicalRadiusAU := APhysicalRadiusAU;
  Result.FGroupId := ParentBody.GroupId;
  Result.FParentBodyId := ParentBody.Id;
  Result.FOrbit := DefaultOrbitDefinition;
  FBodies.Add(Result);
end;

function TScenario.AddGroup(const AName: string;
  const AKind: TScenarioGroupKind): TScenarioGroup;
var
  Group: TScenarioGroup;
begin
  if AKind = sgPlanets then
    raise EArgumentException.Create(
      'The built-in Planets group cannot be created manually.');
  if Trim(AName) = '' then
    raise EArgumentException.Create('A group name is required.');
  for Group in FGroups do
    if SameText(Group.Name, AName) then
      raise EArgumentException.Create('A group with this name already exists.');

  Result := TScenarioGroup.Create;
  Result.FId := AllocateObjectId;
  Result.FName := AName;
  Result.FKind := AKind;
  FGroups.Add(Result);
end;

function TScenario.Validate(out AError: string): Boolean;
var
  I, J: Integer;
  Body, OtherBody, ParentBody: TScenarioBody;
  Group, OtherGroup: TScenarioGroup;
  Orbit: TScenarioOrbitDefinition;
  StarCount: Integer;
begin
  AError := '';
  Result := False;

  if (FVersion <> 1) or (FGroups.Count = 0) or
     (FGroups[0].Kind <> sgPlanets) then
  begin
    AError := 'The scenario structure is invalid.';
    Exit;
  end;

  for I := 0 to FGroups.Count - 1 do
  begin
    Group := FGroups[I];
    if (Group.Id = 0) or (Trim(Group.Name) = '') then
    begin
      AError := 'A scenario group has an invalid ID or name.';
      Exit;
    end;
    for J := I + 1 to FGroups.Count - 1 do
    begin
      OtherGroup := FGroups[J];
      if (Group.Id = OtherGroup.Id) or SameText(Group.Name, OtherGroup.Name) then
      begin
        AError := 'Scenario group IDs and names must be unique.';
        Exit;
      end;
    end;
  end;

  StarCount := 0;
  for I := 0 to FBodies.Count - 1 do
  begin
    Body := FBodies[I];
    if (Body.Id = 0) or (Trim(Body.Name) = '') then
    begin
      AError := 'A scenario body has an invalid ID or name.';
      Exit;
    end;
    if not IsFiniteValue(Body.MassSolar) or (Body.MassSolar <= 0.0) or
       not IsFiniteValue(Body.PhysicalRadiusAU) or
       (Body.PhysicalRadiusAU <= 0.0) then
    begin
      AError := 'Body mass and physical radius must be finite and positive.';
      Exit;
    end;
    if (Body.GroupId <> 0) and (FindGroup(Body.GroupId) = nil) then
    begin
      AError := 'A body refers to a group that does not exist.';
      Exit;
    end;

    if Body.Kind = bkStar then
    begin
      Inc(StarCount);
      if (Body.Id <> FCentralStarId) or (Body.ParentBodyId <> 0) then
      begin
        AError := 'The central star relationship is invalid.';
        Exit;
      end;
    end
    else if Body.Kind = bkNaturalSatellite then
    begin
      ParentBody := FindBody(Body.ParentBodyId);
      if (ParentBody = nil) or (ParentBody.Kind <> bkPlanet) then
      begin
        AError := 'A natural satellite must have an existing planet as its parent.';
        Exit;
      end;
      if Body.GroupId <> ParentBody.GroupId then
      begin
        AError := 'A satellite must belong to the same group as its parent planet.';
        Exit;
      end;
    end
    else if Body.ParentBodyId <> 0 then
    begin
      AError := 'Only natural satellites may have a parent body.';
      Exit;
    end;

    Orbit := Body.Orbit;
    if not (Orbit.Mode in [somKeplerianElements, somInitialVelocity]) or
       not (Orbit.SizeMode in [osmSemiMajorAxis, osmPeriod, osmPeriapsis,
         osmApoapsis, osmPeriapsisAndApoapsis]) or
       not IsFiniteValue(Orbit.Eccentricity) or
       (Orbit.Eccentricity < 0.0) or
       not IsFiniteValue(Orbit.InclinationRad) or
       (Orbit.InclinationRad < 0.0) or (Orbit.InclinationRad > Pi) or
       not IsFiniteValue(Orbit.ArgumentPeriapsisRad) or
       not IsFiniteValue(Orbit.TrueAnomalyRad) then
    begin
      AError := 'Orbital mode, angles, or eccentricity are invalid.';
      Exit;
    end;

    case Orbit.Mode of
      somKeplerianElements:
        case Orbit.SizeMode of
          osmSemiMajorAxis:
            if not IsFiniteValue(Orbit.SemiMajorAxisAU) or
               (Orbit.SemiMajorAxisAU = 0.0) or
               ((Orbit.Eccentricity < 1.0) and
                (Orbit.SemiMajorAxisAU <= 0.0)) or
               ((Orbit.Eccentricity > 1.0) and
                (Orbit.SemiMajorAxisAU >= 0.0)) or
               (Orbit.Eccentricity = 1.0) then
            begin
              AError := 'Semi-major axis sign must match an elliptic or hyperbolic orbit.';
              Exit;
            end;
          osmPeriod:
            if not IsFiniteValue(Orbit.PeriodDays) or
               (Orbit.PeriodDays <= 0.0) or (Orbit.Eccentricity >= 1.0) then
            begin
              AError := 'Period input requires a positive period and an elliptic orbit.';
              Exit;
            end;
          osmPeriapsis:
            if not IsFiniteValue(Orbit.PeriapsisAU) or
               (Orbit.PeriapsisAU <= 0.0) then
            begin
              AError := 'Periapsis distance must be finite and positive.';
              Exit;
            end;
          osmApoapsis:
            if not IsFiniteValue(Orbit.ApoapsisAU) or
               (Orbit.ApoapsisAU <= 0.0) or (Orbit.Eccentricity >= 1.0) then
            begin
              AError := 'Apoapsis input requires a positive distance and an elliptic orbit.';
              Exit;
            end;
          osmPeriapsisAndApoapsis:
            if not IsFiniteValue(Orbit.PeriapsisAU) or
               not IsFiniteValue(Orbit.ApoapsisAU) or
               (Orbit.PeriapsisAU <= 0.0) or
               (Orbit.ApoapsisAU <= Orbit.PeriapsisAU) then
            begin
              AError := 'Apoapsis must be greater than a positive periapsis distance.';
              Exit;
            end;
        end;
      somInitialVelocity:
        if not IsFiniteValue(Orbit.InitialRadiusAU) or
           (Orbit.InitialRadiusAU <= 0.0) or
           not IsFiniteValue(Orbit.InitialSpeedAUPerDay) or
           (Orbit.InitialSpeedAUPerDay <= 0.0) or
           not IsFiniteValue(Orbit.DirectionAngleDeg) or
           (Orbit.DirectionAngleDeg < 0.0) or
           (Orbit.DirectionAngleDeg > 180.0) then
        begin
          AError := 'Initial position, speed, or direction is invalid.';
          Exit;
        end;
    end;

    for J := I + 1 to FBodies.Count - 1 do
    begin
      OtherBody := FBodies[J];
      if (Body.Id = OtherBody.Id) or SameText(Body.Name, OtherBody.Name) then
      begin
        AError := 'Scenario body IDs and names must be unique.';
        Exit;
      end;
    end;
  end;

  if (FBodies.Count = 0) and (FCentralStarId <> 0) then
  begin
    AError := 'An empty scenario cannot reference a central star.';
    Exit;
  end;
  if (FBodies.Count > 0) and (StarCount <> 1) then
  begin
    AError := 'A non-empty scenario must contain exactly one central star.';
    Exit;
  end;
  if (StarCount = 1) and (FindBody(FCentralStarId) = nil) then
  begin
    AError := 'The central star ID does not refer to a scenario body.';
    Exit;
  end;

  Result := True;
end;

end.
