unit PlanetarySystem.Simulation.Scenario;

interface

uses
  System.Classes,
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
    function GetBody(AIndex: Integer): TScenarioBody;
    function GetGroup(AIndex: Integer): TScenarioGroup;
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
    function DeleteBody(const AId: TBodyId): Boolean;
    function AddGroup(const AName: string;
      const AKind: TScenarioGroupKind = sgManual): TScenarioGroup;

    function FindBody(const AId: TBodyId): TScenarioBody;
    function FindGroup(const AId: TScenarioObjectId): TScenarioGroup;
    function Validate(out AError: string): Boolean;
    function ToJSON: string;
    class function FromJSON(const AJSON: string): TScenario; static;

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
  System.Math,
  System.JSON,
  PlanetarySystem.Core.NumericFormat;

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

function TScenario.GetBody(AIndex: Integer): TScenarioBody;
begin
  Result := FBodies[AIndex];
end;

function TScenario.GetGroup(AIndex: Integer): TScenarioGroup;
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

function TScenario.DeleteBody(const AId: TBodyId): Boolean;
var
  I: Integer;
  Body: TScenarioBody;
begin
  Result := False;
  Body := FindBody(AId);
  if Body = nil then
    Exit;

  // The current scenario model requires exactly one central star whenever
  // bodies exist. Removing it therefore removes the complete system.
  if Body.Kind = bkStar then
  begin
    FBodies.Clear;
    FCentralStarId := 0;
    Exit(True);
  end;

  // Natural satellites cannot remain in the scenario without their planet.
  if Body.Kind = bkPlanet then
    for I := FBodies.Count - 1 downto 0 do
      if FBodies[I].ParentBodyId = AId then
        FBodies.Delete(I);

  for I := 0 to FBodies.Count - 1 do
    if FBodies[I].Id = AId then
    begin
      FBodies.Delete(I);
      Exit(True);
    end;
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


function JSONRequiredValue(const AObject: TJSONObject; const AName: string): TJSONValue;
begin
  Result := AObject.GetValue(AName);
  if not Assigned(Result) then raise EConvertError.CreateFmt('Missing JSON field: %s', [AName]);
end;

function JSONString(const AObject: TJSONObject; const AName: string): string;
var V: TJSONValue;
begin
  V := JSONRequiredValue(AObject, AName);
  if not (V is TJSONString) then raise EConvertError.CreateFmt('Invalid JSON string: %s', [AName]);
  Result := V.Value;
end;

function JSONUInt64(const AObject: TJSONObject; const AName: string): UInt64;
var V: TJSONValue;
begin
  V := JSONRequiredValue(AObject, AName);
  if not (V is TJSONString) or not TryStrToUInt64(V.Value, Result) then raise EConvertError.CreateFmt('Invalid JSON unsigned integer: %s', [AName]);
end;

function JSONInteger(const AObject: TJSONObject; const AName: string): Integer;
var V: TJSONValue;
begin
  V := JSONRequiredValue(AObject, AName);
  if not (V is TJSONNumber) or not TryStrToInt(V.Value, Result) then raise EConvertError.CreateFmt('Invalid JSON integer: %s', [AName]);
end;

function JSONDouble(const AObject: TJSONObject; const AName: string): Double;
var V: TJSONValue; FS: TFormatSettings;
begin
  V := JSONRequiredValue(AObject, AName);
  if not (V is TJSONNumber) then raise EConvertError.CreateFmt('Invalid JSON number: %s', [AName]);
  FS := TFormatSettings.Invariant;
  if not TryStrToFloat(V.Value, Result, FS) or IsNan(Result) or IsInfinite(Result) then
    raise EConvertError.CreateFmt('Invalid JSON number: %s', [AName]);
end;

function JSONBoolean(const AObject: TJSONObject; const AName: string): Boolean;
var V: TJSONValue;
begin
  V := JSONRequiredValue(AObject, AName);
  if not (V is TJSONBool) then raise EConvertError.CreateFmt('Invalid JSON Boolean: %s', [AName]);
  Result := TJSONBool(V).AsBoolean;
end;

function JSONObject(const AValue: TJSONValue; const AName: string): TJSONObject;
begin
  if not (AValue is TJSONObject) then raise EConvertError.CreateFmt('Expected JSON object: %s', [AName]);
  Result := TJSONObject(AValue);
end;

function JSONArray(const AValue: TJSONValue; const AName: string): TJSONArray;
begin
  if not (AValue is TJSONArray) then raise EConvertError.CreateFmt('Expected JSON array: %s', [AName]);
  Result := TJSONArray(AValue);
end;

procedure AddJSONUInt64(const AObject: TJSONObject; const AName: string; const AValue: UInt64);
begin
  AObject.AddPair(AName, UIntToStr(AValue));
end;

procedure AddJSONDouble(const AObject: TJSONObject; const AName: string; const AValue: Double);
begin
  AObject.AddPair(AName, TJSONNumber.Create(
    DoubleToStringRoundTrip(AValue, TFormatSettings.Invariant)));
end;

function TScenario.ToJSON: string;
var Root, Item, OrbitObject: TJSONObject; GroupsArray, BodiesArray: TJSONArray;
  Body: TScenarioBody; Group: TScenarioGroup; Orbit: TScenarioOrbitDefinition;
  ErrorText: string;
begin
  if not Validate(ErrorText) then
    raise EArgumentException.Create('Invalid scenario: ' + ErrorText);
  Root := TJSONObject.Create;
  try
    Root.AddPair('Format', 'PlanetarySystemScenario');
    Root.AddPair('Version', TJSONNumber.Create(FVersion));
    AddJSONUInt64(Root, 'NextObjectId', FNextObjectId);
    AddJSONUInt64(Root, 'CentralStarId', UInt64(FCentralStarId));
    Root.AddPair('Notes', FNotes);
    GroupsArray := TJSONArray.Create;
    Root.AddPair('Groups', GroupsArray);
    for Group in FGroups do
    begin
      Item := TJSONObject.Create; GroupsArray.AddElement(Item);
      AddJSONUInt64(Item, 'Id', Group.Id);
      Item.AddPair('Name', Group.Name);
      Item.AddPair('Kind', TJSONNumber.Create(Ord(Group.Kind)));
    end;
    BodiesArray := TJSONArray.Create;
    Root.AddPair('Bodies', BodiesArray);
    for Body in FBodies do
    begin
      Item := TJSONObject.Create; BodiesArray.AddElement(Item);
      AddJSONUInt64(Item, 'Id', UInt64(Body.Id));
      Item.AddPair('Name', Body.Name);
      Item.AddPair('Kind', TJSONNumber.Create(Ord(Body.Kind)));
      AddJSONDouble(Item, 'MassSolar', Body.MassSolar);
      AddJSONDouble(Item, 'PhysicalRadiusAU', Body.PhysicalRadiusAU);
      AddJSONUInt64(Item, 'GroupId', Body.GroupId);
      AddJSONUInt64(Item, 'ParentBodyId', UInt64(Body.ParentBodyId));
      Orbit := Body.Orbit;
      OrbitObject := TJSONObject.Create; Item.AddPair('Orbit', OrbitObject);
      OrbitObject.AddPair('Mode', TJSONNumber.Create(Ord(Orbit.Mode)));
      OrbitObject.AddPair('SizeMode', TJSONNumber.Create(Ord(Orbit.SizeMode)));
      AddJSONDouble(OrbitObject, 'SemiMajorAxisAU', Orbit.SemiMajorAxisAU);
      AddJSONDouble(OrbitObject, 'PeriodDays', Orbit.PeriodDays);
      AddJSONDouble(OrbitObject, 'PeriapsisAU', Orbit.PeriapsisAU);
      AddJSONDouble(OrbitObject, 'ApoapsisAU', Orbit.ApoapsisAU);
      AddJSONDouble(OrbitObject, 'Eccentricity', Orbit.Eccentricity);
      AddJSONDouble(OrbitObject, 'InclinationRad', Orbit.InclinationRad);
      AddJSONDouble(OrbitObject, 'ArgumentPeriapsisRad', Orbit.ArgumentPeriapsisRad);
      AddJSONDouble(OrbitObject, 'TrueAnomalyRad', Orbit.TrueAnomalyRad);
      AddJSONDouble(OrbitObject, 'InitialRadiusAU', Orbit.InitialRadiusAU);
      AddJSONDouble(OrbitObject, 'InitialSpeedAUPerDay', Orbit.InitialSpeedAUPerDay);
      AddJSONDouble(OrbitObject, 'DirectionAngleDeg', Orbit.DirectionAngleDeg);
      OrbitObject.AddPair('Prograde', TJSONBool.Create(Orbit.Prograde));
    end;
    Result := Root.Format(2);
  finally Root.Free; end;
end;

class function TScenario.FromJSON(const AJSON: string): TScenario;
var RootValue, V: TJSONValue; Root, Item, OrbitObject: TJSONObject;
  GroupsArray, BodiesArray: TJSONArray; I, K: Integer; MaxId: UInt64;
  Group: TScenarioGroup; Body: TScenarioBody; Orbit: TScenarioOrbitDefinition;
  ErrorText: string;
begin
  RootValue := TJSONObject.ParseJSONValue(AJSON);
  if not Assigned(RootValue) then raise EConvertError.Create('Scenario file contains invalid JSON.');
  try
    Root := JSONObject(RootValue, 'root');
    if JSONString(Root, 'Format') <> 'PlanetarySystemScenario' then
      raise EConvertError.Create('Unrecognized scenario file format.');
    if JSONInteger(Root, 'Version') <> 1 then
      raise EConvertError.Create('Unsupported scenario format version.');
    Result := TScenario.Create;
    try
      Result.FGroups.Clear; Result.FBodies.Clear;
      Result.FNotes := JSONString(Root, 'Notes');
      Result.FCentralStarId := TBodyId(JSONUInt64(Root, 'CentralStarId'));
      Result.FNextObjectId := JSONUInt64(Root, 'NextObjectId');
      MaxId := 0;
      GroupsArray := JSONArray(JSONRequiredValue(Root, 'Groups'), 'Groups');
      for I := 0 to GroupsArray.Count - 1 do
      begin
        Item := JSONObject(GroupsArray.Items[I], 'Group');
        Group := TScenarioGroup.Create;
        try
          Group.FId := JSONUInt64(Item, 'Id');
          Group.FName := JSONString(Item, 'Name');
          K := JSONInteger(Item, 'Kind');
          if (K < Ord(Low(TScenarioGroupKind))) or (K > Ord(High(TScenarioGroupKind))) then
            raise EConvertError.Create('Invalid scenario group kind.');
          Group.FKind := TScenarioGroupKind(K);
          Result.FGroups.Add(Group); Group := nil;
        finally Group.Free; end;
        if Result.Groups[I].Id > MaxId then MaxId := Result.Groups[I].Id;
      end;
      BodiesArray := JSONArray(JSONRequiredValue(Root, 'Bodies'), 'Bodies');
      for I := 0 to BodiesArray.Count - 1 do
      begin
        Item := JSONObject(BodiesArray.Items[I], 'Body');
        Body := TScenarioBody.Create;
        try
          Body.FId := TBodyId(JSONUInt64(Item, 'Id'));
          Body.FName := JSONString(Item, 'Name');
          K := JSONInteger(Item, 'Kind');
          if (K < Ord(Low(TBodyKind))) or (K > Ord(High(TBodyKind))) then
            raise EConvertError.Create('Invalid scenario body kind.');
          Body.FKind := TBodyKind(K);
          Body.FMassSolar := JSONDouble(Item, 'MassSolar');
          Body.FPhysicalRadiusAU := JSONDouble(Item, 'PhysicalRadiusAU');
          Body.FGroupId := JSONUInt64(Item, 'GroupId');
          Body.FParentBodyId := TBodyId(JSONUInt64(Item, 'ParentBodyId'));
          OrbitObject := JSONObject(JSONRequiredValue(Item, 'Orbit'), 'Orbit');
          K := JSONInteger(OrbitObject, 'Mode');
          if (K < Ord(Low(TScenarioOrbitMode))) or (K > Ord(High(TScenarioOrbitMode))) then
            raise EConvertError.Create('Invalid orbital mode.');
          Orbit.Mode := TScenarioOrbitMode(K);
          K := JSONInteger(OrbitObject, 'SizeMode');
          if (K < Ord(Low(TScenarioOrbitSizeMode))) or (K > Ord(High(TScenarioOrbitSizeMode))) then
            raise EConvertError.Create('Invalid orbital size mode.');
          Orbit.SizeMode := TScenarioOrbitSizeMode(K);
          Orbit.SemiMajorAxisAU := JSONDouble(OrbitObject, 'SemiMajorAxisAU');
          Orbit.PeriodDays := JSONDouble(OrbitObject, 'PeriodDays');
          Orbit.PeriapsisAU := JSONDouble(OrbitObject, 'PeriapsisAU');
          Orbit.ApoapsisAU := JSONDouble(OrbitObject, 'ApoapsisAU');
          Orbit.Eccentricity := JSONDouble(OrbitObject, 'Eccentricity');
          Orbit.InclinationRad := JSONDouble(OrbitObject, 'InclinationRad');
          Orbit.ArgumentPeriapsisRad := JSONDouble(OrbitObject, 'ArgumentPeriapsisRad');
          Orbit.TrueAnomalyRad := JSONDouble(OrbitObject, 'TrueAnomalyRad');
          Orbit.InitialRadiusAU := JSONDouble(OrbitObject, 'InitialRadiusAU');
          Orbit.InitialSpeedAUPerDay := JSONDouble(OrbitObject, 'InitialSpeedAUPerDay');
          Orbit.DirectionAngleDeg := JSONDouble(OrbitObject, 'DirectionAngleDeg');
          Orbit.Prograde := JSONBoolean(OrbitObject, 'Prograde');
          Body.FOrbit := Orbit;
          Result.FBodies.Add(Body); Body := nil;
        finally Body.Free; end;
        if UInt64(Result.Bodies[I].Id) > MaxId then MaxId := UInt64(Result.Bodies[I].Id);
      end;
      if Result.FNextObjectId <= MaxId then
        raise EConvertError.Create('Next scenario object ID is not greater than existing IDs.');
      if not Result.Validate(ErrorText) then
        raise EConvertError.Create('Invalid scenario: ' + ErrorText);
    except Result.Free; raise; end;
  finally RootValue.Free; end;
end;

function TScenario.Validate(out AError: string): Boolean;
var
  I, J: Integer;
  Body, OtherBody, ParentBody: TScenarioBody;
  Group, OtherGroup: TScenarioGroup;
  Orbit: TScenarioOrbitDefinition;
  StarCount: Integer;
  MaxObjectId: UInt64;
begin
  AError := '';
  Result := False;

  if (FVersion <> 1) or (FGroups.Count = 0) or
     (FGroups[0].Kind <> sgPlanets) then
  begin
    AError := 'The scenario structure is invalid.';
    Exit;
  end;

  MaxObjectId := 0;
  for I := 0 to FGroups.Count - 1 do
  begin
    Group := FGroups[I];
    if (Group.Id = 0) or (Trim(Group.Name) = '') then
    begin
      AError := 'A scenario group has an invalid ID or name.';
      Exit;
    end;
    if Group.Id > MaxObjectId then
      MaxObjectId := Group.Id;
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
    if UInt64(Body.Id) > MaxObjectId then
      MaxObjectId := UInt64(Body.Id);
    if FindGroup(TScenarioObjectId(Body.Id)) <> nil then
    begin
      AError := 'Scenario group and body IDs must share one unique namespace.';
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

  if FNextObjectId <= MaxObjectId then
  begin
    AError := 'The next scenario object ID is not greater than existing IDs.';
    Exit;
  end;

  Result := True;
end;

end.
