unit PlanetarySystem.Simulation.Persistence;

interface

uses
  System.Generics.Collections,
  PlanetarySystem.Simulation.Checkpoint;

procedure SaveCheckpointToFile(const ACheckpoint: TSimulationCheckpoint;
  const AFileName: string);
function LoadCheckpointFromFile(const AFileName: string): TSimulationCheckpoint;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.IOUtils,
  System.Math,
  Winapi.Windows,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Physics.Events.Encounters,
  PlanetarySystem.Simulation.Trajectories,
  PlanetarySystem.Core.NumericFormat;

function NumberValue(const AObject: TJSONObject; const AName: string;
  const ADefault: Double = 0.0): Double;
var
  V: TJSONValue;
  FS: TFormatSettings;
begin
  V := AObject.GetValue(AName);
  if not (V is TJSONNumber) then
    raise EConvertError.CreateFmt('Missing or invalid numeric value: %s', [AName]);
  FS := TFormatSettings.Invariant;
  if not TryStrToFloat(V.Value, Result, FS) or
     IsNan(Result) or IsInfinite(Result) then
    raise EConvertError.CreateFmt('Invalid numeric value: %s', [AName]);
end;

function IntegerValue(const AObject: TJSONObject; const AName: string;
  const ADefault: Integer = 0): Integer;
var
  V: TJSONValue;
begin
  Result := ADefault;
  V := AObject.GetValue(AName);
  if Assigned(V) and not TryStrToInt(V.Value, Result) then
    raise EConvertError.CreateFmt('Invalid integer value: %s', [AName]);
end;

function UInt64Value(const AObject: TJSONObject; const AName: string;
  const ADefault: UInt64 = 0): UInt64;
var
  V: TJSONValue;
begin
  Result := ADefault;
  V := AObject.GetValue(AName);
  if Assigned(V) and not TryStrToUInt64(V.Value, Result) then
    raise EConvertError.CreateFmt('Invalid unsigned integer value: %s', [AName]);
end;

function StringValue(const AObject: TJSONObject; const AName: string;
  const ADefault: string = ''): string;
var
  V: TJSONValue;
begin
  Result := ADefault;
  V := AObject.GetValue(AName);
  if Assigned(V) then
    Result := V.Value;
end;

procedure AddNumber(AObject: TJSONObject; const AName: string;
  const AValue: Double);
begin
  AObject.AddPair(AName, TJSONNumber.Create(
    DoubleToStringRoundTrip(AValue, TFormatSettings.Invariant)));
end;

procedure AddUInt64(AObject: TJSONObject; const AName: string;
  const AValue: UInt64);
begin
  AObject.AddPair(AName, UIntToStr(AValue));
end;

function RequireObject(AValue: TJSONValue; const AName: string): TJSONObject;
begin
  if not (AValue is TJSONObject) then
    raise EConvertError.CreateFmt('Expected JSON object: %s', [AName]);
  Result := TJSONObject(AValue);
end;

function RequireArray(AValue: TJSONValue; const AName: string): TJSONArray;
begin
  if not (AValue is TJSONArray) then
    raise EConvertError.CreateFmt('Expected JSON array: %s', [AName]);
  Result := TJSONArray(AValue);
end;

procedure SaveCheckpointToFile(const ACheckpoint: TSimulationCheckpoint;
  const AFileName: string);
var
  Root, StateObject, BodyObject, EventObject, EncounterObject,
    TrajectoryObject, PointObject: TJSONObject;
  Bodies, Events, Encounters, EscapeFlags, Trajectories, Points: TJSONArray;
  I, J: Integer;
  E: TSystemEvent;
  TempFile, ErrorText: string;
  Trajectory: TBodyTrajectory;
  Point: TTrajectoryPoint;
begin
  if (ACheckpoint = nil) or (ACheckpoint.State = nil) then
    raise EArgumentNilException.Create('ACheckpoint');
  if not ACheckpoint.State.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid checkpoint state: ' + ErrorText);
  if Trim(AFileName) = '' then
    raise EArgumentException.Create('AFileName must not be empty.');

  Root := TJSONObject.Create;
  try
    Root.AddPair('Format', 'PlanetarySystemCheckpoint');
    Root.AddPair('Version', TJSONNumber.Create(4));
    if Trim(ACheckpoint.ScenarioJSON) = '' then
      raise EArgumentException.Create('Checkpoint scenario JSON is required.');
    Root.AddPair('ScenarioJSON', ACheckpoint.ScenarioJSON);
    AddNumber(Root, 'TrajectoryHistoryDays', ACheckpoint.TrajectoryHistoryDays);
    AddNumber(Root, 'TrajectoryDistanceAU', ACheckpoint.TrajectoryDistanceAU);
    AddNumber(Root, 'TimeStepDays', ACheckpoint.TimeStepDays);
    AddUInt64(Root, 'CompletedSteps', ACheckpoint.CompletedSteps);
    AddNumber(Root, 'TargetSimulationDaysPerSecond',
      ACheckpoint.TargetSimulationDaysPerSecond);

    StateObject := TJSONObject.Create;
    Root.AddPair('State', StateObject);
    AddNumber(StateObject, 'TimeDays', ACheckpoint.State.TimeDays);
    Bodies := TJSONArray.Create;
    StateObject.AddPair('Bodies', Bodies);
    for I := 0 to ACheckpoint.State.BodyCount - 1 do
    begin
      BodyObject := TJSONObject.Create;
      Bodies.AddElement(BodyObject);
      AddUInt64(BodyObject, 'Id', ACheckpoint.State.BodyInfo[I].Id);
      BodyObject.AddPair('Name', ACheckpoint.State.BodyInfo[I].Name);
      BodyObject.AddPair('Kind',
        TJSONNumber.Create(Ord(ACheckpoint.State.BodyInfo[I].Kind)));
      AddNumber(BodyObject, 'MassSolar', ACheckpoint.State.MassSolar[I]);
      AddNumber(BodyObject, 'RadiusAU', ACheckpoint.State.RadiusAU[I]);
      AddNumber(BodyObject, 'PositionXAU', ACheckpoint.State.PositionXAU[I]);
      AddNumber(BodyObject, 'PositionYAU', ACheckpoint.State.PositionYAU[I]);
      AddNumber(BodyObject, 'PositionZAU', ACheckpoint.State.PositionZAU[I]);
      AddNumber(BodyObject, 'VelocityXAUPerDay',
        ACheckpoint.State.VelocityXAUPerDay[I]);
      AddNumber(BodyObject, 'VelocityYAUPerDay',
        ACheckpoint.State.VelocityYAUPerDay[I]);
      AddNumber(BodyObject, 'VelocityZAUPerDay',
        ACheckpoint.State.VelocityZAUPerDay[I]);
    end;

    Events := TJSONArray.Create;
    Root.AddPair('Events', Events);
    for E in ACheckpoint.Events do
    begin
      EventObject := TJSONObject.Create;
      Events.AddElement(EventObject);
      AddUInt64(EventObject, 'Sequence', E.Sequence);
      EventObject.AddPair('Kind', TJSONNumber.Create(Ord(E.Kind)));
      AddNumber(EventObject, 'TimeDays', E.TimeDays);
      AddUInt64(EventObject, 'BodyIdA', E.BodyIdA);
      AddUInt64(EventObject, 'BodyIdB', E.BodyIdB);
      EventObject.AddPair('BodyNameA', E.BodyNameA);
      EventObject.AddPair('BodyNameB', E.BodyNameB);
      AddNumber(EventObject, 'DistanceAU', E.DistanceAU);
      AddNumber(EventObject, 'RelativeSpeedAUPerDay', E.RelativeSpeedAUPerDay);
      AddNumber(EventObject, 'InfluenceFraction', E.InfluenceFraction);
      AddNumber(EventObject, 'SpecificOrbitalEnergyAU2PerDay2',
        E.SpecificOrbitalEnergyAU2PerDay2);
    end;

    Encounters := TJSONArray.Create;
    Root.AddPair('PreviousEncounters', Encounters);
    for I := 0 to High(ACheckpoint.PreviousEncounters) do
    begin
      EncounterObject := TJSONObject.Create;
      Encounters.AddElement(EncounterObject);
      EncounterObject.AddPair('BodyIndexA',
        TJSONNumber.Create(ACheckpoint.PreviousEncounters[I].BodyIndexA));
      EncounterObject.AddPair('BodyIndexB',
        TJSONNumber.Create(ACheckpoint.PreviousEncounters[I].BodyIndexB));
      AddNumber(EncounterObject, 'CurrentDistanceAU',
        ACheckpoint.PreviousEncounters[I].CurrentDistanceAU);
      AddNumber(EncounterObject, 'PredictedMinimumDistanceAU',
        ACheckpoint.PreviousEncounters[I].PredictedMinimumDistanceAU);
      AddNumber(EncounterObject, 'CurrentInfluenceFraction',
        ACheckpoint.PreviousEncounters[I].CurrentInfluenceFraction);
      AddNumber(EncounterObject, 'PredictedInfluenceFraction',
        ACheckpoint.PreviousEncounters[I].PredictedInfluenceFraction);
      AddNumber(EncounterObject, 'TimeToClosestApproachDays',
        ACheckpoint.PreviousEncounters[I].TimeToClosestApproachDays);
    end;

    if (Length(ACheckpoint.EscapeReported) <> 0) and
       (Length(ACheckpoint.EscapeReported) <> ACheckpoint.State.BodyCount) then
      raise EArgumentException.Create(
        'Checkpoint escape flags do not match body count.');

    EscapeFlags := TJSONArray.Create;
    Root.AddPair('EscapeReported', EscapeFlags);
    for I := 0 to ACheckpoint.State.BodyCount - 1 do
    begin
      if Length(ACheckpoint.EscapeReported) = 0 then
        EscapeFlags.AddElement(TJSONBool.Create(False))
      else
        EscapeFlags.AddElement(TJSONBool.Create(
          ACheckpoint.EscapeReported[I]));
    end;

    Trajectories := TJSONArray.Create;
    Root.AddPair('Trajectories', Trajectories);
    for Trajectory in ACheckpoint.Trajectories do
    begin
      TrajectoryObject := TJSONObject.Create;
      Trajectories.AddElement(TrajectoryObject);
      AddUInt64(TrajectoryObject, 'BodyId', Trajectory.BodyId);
      Points := TJSONArray.Create;
      TrajectoryObject.AddPair('Points', Points);
      for Point in Trajectory.Points do
      begin
        PointObject := TJSONObject.Create;
        Points.AddElement(PointObject);
        AddNumber(PointObject, 'TimeDays', Point.TimeDays);
        AddNumber(PointObject, 'XAU', Point.XAU);
        AddNumber(PointObject, 'YAU', Point.YAU);
        AddNumber(PointObject, 'ZAU', Point.ZAU);
      end;
    end;

    TempFile := AFileName + '.tmp';
    try
      TFile.WriteAllText(TempFile, Root.Format(2), TEncoding.UTF8);
      if not MoveFileEx(PChar(TempFile), PChar(AFileName),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
        RaiseLastOSError;
    finally
      if TFile.Exists(TempFile) then
        TFile.Delete(TempFile);
    end;
  finally
    Root.Free;
  end;
end;

function LoadCheckpointFromFile(const AFileName: string): TSimulationCheckpoint;
var
  RootValue, StateValue, BodiesValue, EventsValue, EncountersValue,
    EscapeValue, ItemValue, TrajectoriesValue, PointsValue: TJSONValue;
  Root, StateObject, BodyObject, EventObject, EncounterObject,
    TrajectoryObject, PointObject: TJSONObject;
  Bodies, Events, Encounters, EscapeFlags, Trajectories, Points: TJSONArray;
  I, J, KindValue, VersionValue: Integer;
  E: TSystemEvent;
  Encounter: TEncounter;
  Trajectory: TBodyTrajectory;
  Point: TTrajectoryPoint;
  ErrorText: string;
  ScenarioValue: TJSONValue;
begin
  if not TFile.Exists(AFileName) then
    raise EFileNotFoundException.Create('Checkpoint file not found: ' + AFileName);

  RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(AFileName, TEncoding.UTF8));
  if not Assigned(RootValue) then
    raise EConvertError.Create('Checkpoint file contains invalid JSON.');
  try
    Root := RequireObject(RootValue, 'root');
    if StringValue(Root, 'Format') <> 'PlanetarySystemCheckpoint' then
      raise EConvertError.Create('Unrecognized checkpoint file format.');
    VersionValue := IntegerValue(Root, 'Version', 0);
    if VersionValue <> 4 then
      raise EConvertError.Create('Unsupported checkpoint format version.');
    ScenarioValue := Root.GetValue('ScenarioJSON');
    if not (ScenarioValue is TJSONString) or
       (Trim(ScenarioValue.Value) = '') then
      raise EConvertError.Create('Checkpoint scenario JSON is missing or invalid.');

    Result := TSimulationCheckpoint.Create;
    try
      Result.ScenarioJSON := ScenarioValue.Value;
      Result.TimeStepDays := NumberValue(Root, 'TimeStepDays');
      Result.CompletedSteps := UInt64Value(Root, 'CompletedSteps');
      Result.TargetSimulationDaysPerSecond :=
        NumberValue(Root, 'TargetSimulationDaysPerSecond');
      Result.TrajectoryHistoryDays := 1000.0;
      Result.TrajectoryDistanceAU := 0.001;
      if VersionValue >= 2 then
      begin
        if Assigned(Root.GetValue('TrajectoryHistoryDays')) then
          Result.TrajectoryHistoryDays := NumberValue(Root, 'TrajectoryHistoryDays');
        if Assigned(Root.GetValue('TrajectoryDistanceAU')) then
          Result.TrajectoryDistanceAU := NumberValue(Root, 'TrajectoryDistanceAU');
        if (Result.TrajectoryHistoryDays <= 0.0) or
           (Result.TrajectoryDistanceAU <= 0.0) then
          raise EConvertError.Create('Invalid trajectory history settings.');
      end;

      StateValue := Root.GetValue('State');
      StateObject := RequireObject(StateValue, 'State');
      Result.State.TimeDays := NumberValue(StateObject, 'TimeDays');
      BodiesValue := StateObject.GetValue('Bodies');
      Bodies := RequireArray(BodiesValue, 'State.Bodies');
      Result.State.SetBodyCount(Bodies.Count);
      for I := 0 to Bodies.Count - 1 do
      begin
        BodyObject := RequireObject(Bodies.Items[I], 'Body');
        Result.State.BodyInfo[I].Id := UInt64Value(BodyObject, 'Id');
        Result.State.BodyInfo[I].Name := StringValue(BodyObject, 'Name');
        KindValue := IntegerValue(BodyObject, 'Kind', -1);
        if (KindValue < Ord(Low(TBodyKind))) or
           (KindValue > Ord(High(TBodyKind))) then
          raise EConvertError.Create('Invalid body kind in checkpoint.');
        Result.State.BodyInfo[I].Kind := TBodyKind(KindValue);
        Result.State.MassSolar[I] := NumberValue(BodyObject, 'MassSolar');
        Result.State.RadiusAU[I] := NumberValue(BodyObject, 'RadiusAU');
        Result.State.PositionXAU[I] := NumberValue(BodyObject, 'PositionXAU');
        Result.State.PositionYAU[I] := NumberValue(BodyObject, 'PositionYAU');
        Result.State.PositionZAU[I] := NumberValue(BodyObject, 'PositionZAU');
        Result.State.VelocityXAUPerDay[I] :=
          NumberValue(BodyObject, 'VelocityXAUPerDay');
        Result.State.VelocityYAUPerDay[I] :=
          NumberValue(BodyObject, 'VelocityYAUPerDay');
        Result.State.VelocityZAUPerDay[I] :=
          NumberValue(BodyObject, 'VelocityZAUPerDay');
      end;
      if not Result.State.Validate(ErrorText) then
        raise EConvertError.Create('Invalid checkpoint state: ' + ErrorText);

      EventsValue := Root.GetValue('Events');
      Events := RequireArray(EventsValue, 'Events');
      SetLength(Result.Events, Events.Count);
      for I := 0 to Events.Count - 1 do
      begin
        EventObject := RequireObject(Events.Items[I], 'Event');
        E := Default(TSystemEvent);
        E.Sequence := UInt64Value(EventObject, 'Sequence');
        if (E.Sequence = 0) or ((I > 0) and
           (E.Sequence <= Result.Events[I - 1].Sequence)) then
          raise EConvertError.Create('Event sequence numbers are not strictly increasing.');
        KindValue := IntegerValue(EventObject, 'Kind', -1);
        if (KindValue < Ord(Low(TSystemEventKind))) or
           (KindValue > Ord(High(TSystemEventKind))) then
          raise EConvertError.Create('Invalid event kind in checkpoint.');
        E.Kind := TSystemEventKind(KindValue);
        E.TimeDays := NumberValue(EventObject, 'TimeDays');
        E.BodyIdA := UInt64Value(EventObject, 'BodyIdA');
        E.BodyIdB := UInt64Value(EventObject, 'BodyIdB');
        E.BodyNameA := StringValue(EventObject, 'BodyNameA');
        E.BodyNameB := StringValue(EventObject, 'BodyNameB');
        E.DistanceAU := NumberValue(EventObject, 'DistanceAU');
        E.RelativeSpeedAUPerDay := NumberValue(EventObject, 'RelativeSpeedAUPerDay');
        E.InfluenceFraction := NumberValue(EventObject, 'InfluenceFraction');
        E.SpecificOrbitalEnergyAU2PerDay2 :=
          NumberValue(EventObject, 'SpecificOrbitalEnergyAU2PerDay2');
        Result.Events[I] := E;
      end;

      EncountersValue := Root.GetValue('PreviousEncounters');
      if Assigned(EncountersValue) then
      begin
        Encounters := RequireArray(EncountersValue, 'PreviousEncounters');
        SetLength(Result.PreviousEncounters, Encounters.Count);
        for I := 0 to Encounters.Count - 1 do
        begin
          EncounterObject := RequireObject(Encounters.Items[I], 'Encounter');
          Encounter := Default(TEncounter);
          Encounter.BodyIndexA := IntegerValue(EncounterObject, 'BodyIndexA');
          Encounter.BodyIndexB := IntegerValue(EncounterObject, 'BodyIndexB');
          Encounter.CurrentDistanceAU := NumberValue(EncounterObject, 'CurrentDistanceAU');
          Encounter.PredictedMinimumDistanceAU :=
            NumberValue(EncounterObject, 'PredictedMinimumDistanceAU');
          Encounter.CurrentInfluenceFraction :=
            NumberValue(EncounterObject, 'CurrentInfluenceFraction');
          Encounter.PredictedInfluenceFraction :=
            NumberValue(EncounterObject, 'PredictedInfluenceFraction');
          Encounter.TimeToClosestApproachDays :=
            NumberValue(EncounterObject, 'TimeToClosestApproachDays');
          if (Encounter.BodyIndexA < 0) or
             (Encounter.BodyIndexA >= Result.State.BodyCount) or
             (Encounter.BodyIndexB < 0) or
             (Encounter.BodyIndexB >= Result.State.BodyCount) then
            raise EConvertError.Create('Encounter body index is out of range.');
          Result.PreviousEncounters[I] := Encounter;
        end;
      end;

      EscapeValue := Root.GetValue('EscapeReported');
      if Assigned(EscapeValue) then
      begin
        EscapeFlags := RequireArray(EscapeValue, 'EscapeReported');
        if EscapeFlags.Count <> Result.State.BodyCount then
          raise EConvertError.Create('EscapeReported count does not match body count.');
        SetLength(Result.EscapeReported, EscapeFlags.Count);
        for I := 0 to EscapeFlags.Count - 1 do
        begin
          ItemValue := EscapeFlags.Items[I];
          if not (ItemValue is TJSONBool) then
            raise EConvertError.Create('Invalid EscapeReported flag.');
          Result.EscapeReported[I] := TJSONBool(ItemValue).AsBoolean;
        end;
      end
      else
        SetLength(Result.EscapeReported, Result.State.BodyCount);

      TrajectoriesValue := Root.GetValue('Trajectories');
      if Assigned(TrajectoriesValue) then
      begin
        Trajectories := RequireArray(TrajectoriesValue, 'Trajectories');
        if Trajectories.Count > Result.State.BodyCount then
          raise EConvertError.Create('Trajectory count exceeds body count.');
        SetLength(Result.Trajectories, Trajectories.Count);
        for I := 0 to Trajectories.Count - 1 do
        begin
          TrajectoryObject := RequireObject(Trajectories.Items[I], 'Trajectory');
          Trajectory := Default(TBodyTrajectory);
          Trajectory.BodyId := UInt64Value(TrajectoryObject, 'BodyId');
          PointsValue := TrajectoryObject.GetValue('Points');
          Points := RequireArray(PointsValue, 'Trajectory.Points');
          SetLength(Trajectory.Points, Points.Count);
          for J := 0 to Points.Count - 1 do
          begin
            PointObject := RequireObject(Points.Items[J], 'Trajectory.Point');
            Point.TimeDays := NumberValue(PointObject, 'TimeDays');
            Point.XAU := NumberValue(PointObject, 'XAU');
            Point.YAU := NumberValue(PointObject, 'YAU');
            Point.ZAU := NumberValue(PointObject, 'ZAU');
            Trajectory.Points[J] := Point;
          end;
          Result.Trajectories[I] := Trajectory;
        end;
      end;
    except
      Result.Free;
      raise;
    end;
  finally
    RootValue.Free;
  end;
end;

end.
