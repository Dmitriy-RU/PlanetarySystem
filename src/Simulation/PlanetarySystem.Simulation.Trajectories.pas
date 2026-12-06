unit PlanetarySystem.Simulation.Trajectories;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types;

type
  TTrajectoryPoint = record
    TimeDays: Double;
    XAU: Double;
    YAU: Double;
    ZAU: Double;
  end;

  TBodyTrajectory = record
    BodyId: TBodyId;
    Points: TArray<TTrajectoryPoint>;
  end;

  TTrajectorySnapshot = TArray<TBodyTrajectory>;

  TTrajectoryHistory = class
  private
    FTrajectories: TTrajectorySnapshot;
    FCounts: TArray<Integer>;
    FCapacities: TArray<Integer>;
    procedure AppendPoint(const AIndex: Integer;
      const APoint: TTrajectoryPoint);
    function PointAt(const AIndex, ALogicalIndex: Integer): TTrajectoryPoint;
  public
    procedure Initialize(const AState: TSystemState);
    procedure AddState(const AState: TSystemState;
      const ADistanceAU: Double; const AAdaptiveRecording: Boolean);
    function GetSnapshot: TTrajectorySnapshot;
    procedure RestoreSnapshot(const ASnapshot: TTrajectorySnapshot;
      const AState: TSystemState);
  end;

implementation

uses
  System.Math,
  System.SysUtils;

procedure TTrajectoryHistory.AppendPoint(const AIndex: Integer;
  const APoint: TTrajectoryPoint);
var
  LNewCapacity: Integer;
begin
  if (AIndex < 0) or (AIndex >= Length(FTrajectories)) then
    Exit;

  if FCounts[AIndex] >= FCapacities[AIndex] then
  begin
    if FCapacities[AIndex] = 0 then
      LNewCapacity := 16
    else
    begin
      if FCapacities[AIndex] > High(Integer) div 2 then
        raise EOutOfMemory.Create('Trajectory history capacity overflow.');
      LNewCapacity := FCapacities[AIndex] * 2;
    end;
    if LNewCapacity <= FCapacities[AIndex] then
      raise EOutOfMemory.Create('Trajectory history capacity overflow.');
    SetLength(FTrajectories[AIndex].Points, LNewCapacity);
    FCapacities[AIndex] := LNewCapacity;
  end;

  FTrajectories[AIndex].Points[FCounts[AIndex]] := APoint;
  Inc(FCounts[AIndex]);
end;

function TTrajectoryHistory.PointAt(const AIndex,
  ALogicalIndex: Integer): TTrajectoryPoint;
begin
  Result := FTrajectories[AIndex].Points[ALogicalIndex];
end;

procedure TTrajectoryHistory.Initialize(const AState: TSystemState);
var
  I: Integer;
  P: TTrajectoryPoint;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  SetLength(FTrajectories, AState.BodyCount);
  SetLength(FCounts, AState.BodyCount);
  SetLength(FCapacities, AState.BodyCount);
  for I := 0 to AState.BodyCount - 1 do
  begin
    FTrajectories[I].BodyId := AState.BodyInfo[I].Id;
    FCapacities[I] := 16;
    SetLength(FTrajectories[I].Points, FCapacities[I]);
    FCounts[I] := 1;
    P.TimeDays := AState.TimeDays;
    P.XAU := AState.PositionXAU[I];
    P.YAU := AState.PositionYAU[I];
    P.ZAU := AState.PositionZAU[I];
    FTrajectories[I].Points[0] := P;
  end;
end;

procedure TTrajectoryHistory.AddState(const AState: TSystemState;
  const ADistanceAU: Double; const AAdaptiveRecording: Boolean);
var
  I, J, LLastIndex: Integer;
  P, LastPoint, PreviousPoint: TTrajectoryPoint;
  DX, DY, DZ, DistanceSquared, LineLengthSquared, Projection: Double;
  ClosestX, ClosestY, ClosestZ, DeviationSquared, CurvatureTolerance: Double;
  LFound: Boolean;
begin
  if AState = nil then
    Exit;
  if Length(FTrajectories) <> AState.BodyCount then
    Initialize(AState);

  CurvatureTolerance := ADistanceAU * 0.1;
  for I := 0 to AState.BodyCount - 1 do
  begin
    LFound := False;
    for J := 0 to High(FTrajectories) do
      if FTrajectories[J].BodyId = AState.BodyInfo[I].Id then
      begin
        LFound := True;
        Break;
      end;
    if not LFound then
    begin
      Initialize(AState);
      Exit;
    end;

    P.TimeDays := AState.TimeDays;
    P.XAU := AState.PositionXAU[I];
    P.YAU := AState.PositionYAU[I];
    P.ZAU := AState.PositionZAU[I];

    if not AAdaptiveRecording then
    begin
      AppendPoint(J, P);
      Continue;
    end;

    LLastIndex := FCounts[J] - 1;
    LastPoint := PointAt(J, LLastIndex);
    DX := P.XAU - LastPoint.XAU;
    DY := P.YAU - LastPoint.YAU;
    DZ := P.ZAU - LastPoint.ZAU;
    DistanceSquared := Sqr(DX) + Sqr(DY) + Sqr(DZ);
    DeviationSquared := 0.0;

    if LLastIndex >= 1 then
    begin
      PreviousPoint := PointAt(J, LLastIndex - 1);
      DX := LastPoint.XAU - PreviousPoint.XAU;
      DY := LastPoint.YAU - PreviousPoint.YAU;
      DZ := LastPoint.ZAU - PreviousPoint.ZAU;
      LineLengthSquared := Sqr(DX) + Sqr(DY) + Sqr(DZ);
      if LineLengthSquared > 1.0E-30 then
      begin
        Projection := ((P.XAU - PreviousPoint.XAU) * DX +
          (P.YAU - PreviousPoint.YAU) * DY +
          (P.ZAU - PreviousPoint.ZAU) * DZ) / LineLengthSquared;
        ClosestX := PreviousPoint.XAU + Projection * DX;
        ClosestY := PreviousPoint.YAU + Projection * DY;
        ClosestZ := PreviousPoint.ZAU + Projection * DZ;
        DeviationSquared := Sqr(P.XAU - ClosestX) +
          Sqr(P.YAU - ClosestY) + Sqr(P.ZAU - ClosestZ);
      end;
    end;

    if (DistanceSquared >= Sqr(ADistanceAU)) or
       (DeviationSquared >= Sqr(CurvatureTolerance)) then
      AppendPoint(J, P);
  end;
end;

function TTrajectoryHistory.GetSnapshot: TTrajectorySnapshot;
var
  I: Integer;
begin
  SetLength(Result, Length(FTrajectories));
  for I := 0 to High(FTrajectories) do
  begin
    Result[I].BodyId := FTrajectories[I].BodyId;
    Result[I].Points := Copy(FTrajectories[I].Points, 0, FCounts[I]);
  end;
end;

procedure TTrajectoryHistory.RestoreSnapshot(
  const ASnapshot: TTrajectorySnapshot; const AState: TSystemState);
var
  I, J, K, LCount: Integer;
  LFound: Boolean;
  P: TTrajectoryPoint;
begin
  if AState = nil then
  begin
    FTrajectories := nil;
    FCounts := nil;
    FCapacities := nil;
    Exit;
  end;

  Initialize(AState);
  for I := 0 to AState.BodyCount - 1 do
  begin
    LFound := False;
    for J := 0 to High(ASnapshot) do
      if ASnapshot[J].BodyId = AState.BodyInfo[I].Id then
      begin
        LCount := Length(ASnapshot[J].Points);
        FCapacities[I] := Max(16, LCount);
        SetLength(FTrajectories[I].Points, FCapacities[I]);
        FCounts[I] := 0;
        for K := 0 to LCount - 1 do
        begin
          P := ASnapshot[J].Points[K];
          if P.TimeDays > AState.TimeDays then
            raise EArgumentException.Create(
              'Trajectory point is later than the checkpoint state.');
          if (K > 0) and
             (P.TimeDays <= ASnapshot[J].Points[K - 1].TimeDays) then
            raise EArgumentException.Create(
              'Trajectory points must be in chronological order.');
          FTrajectories[I].Points[K] := P;
          Inc(FCounts[I]);
        end;
        LFound := True;
        Break;
      end;

    if not LFound or (FCounts[I] = 0) then
    begin
      FCapacities[I] := 16;
      SetLength(FTrajectories[I].Points, FCapacities[I]);
      FCounts[I] := 1;
      FTrajectories[I].Points[0].TimeDays := AState.TimeDays;
      FTrajectories[I].Points[0].XAU := AState.PositionXAU[I];
      FTrajectories[I].Points[0].YAU := AState.PositionYAU[I];
      FTrajectories[I].Points[0].ZAU := AState.PositionZAU[I];
    end;
  end;
end;

end.
