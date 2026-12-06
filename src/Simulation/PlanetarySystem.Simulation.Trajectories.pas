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
  private const
    MaxTotalPoints = 500000;
  private
    FTrajectories: TTrajectorySnapshot;
    FCounts: TArray<Integer>;
    FNext: TArray<Integer>;
    FMaxPointsPerBody: Integer;
    procedure AppendPoint(const AIndex: Integer;
      const APoint: TTrajectoryPoint);
    procedure PruneOldPoints(const AIndex: Integer;
      const ACurrentTimeDays, AHistoryDays: Double);
    function PointAt(const AIndex, ALogicalIndex: Integer): TTrajectoryPoint;
  public
    procedure Initialize(const AState: TSystemState);
    procedure Trim(const ACurrentTimeDays, AHistoryDays: Double);
    procedure AddState(const AState: TSystemState;
      const AHistoryDays, ADistanceAU: Double);
    function GetSnapshot: TTrajectorySnapshot;
    procedure RestoreSnapshot(const ASnapshot: TTrajectorySnapshot;
      const AState: TSystemState; const AHistoryDays: Double);
  end;

implementation

uses
  System.Math,
  System.SysUtils;

procedure TTrajectoryHistory.AppendPoint(const AIndex: Integer;
  const APoint: TTrajectoryPoint);
var
  LSlot: Integer;
begin
  if (AIndex < 0) or (AIndex >= Length(FTrajectories)) or
     (FMaxPointsPerBody <= 0) then
    Exit;

  if FCounts[AIndex] < FMaxPointsPerBody then
  begin
    LSlot := (FNext[AIndex] + FCounts[AIndex]) mod FMaxPointsPerBody;
    Inc(FCounts[AIndex]);
  end
  else
  begin
    LSlot := FNext[AIndex];
    FNext[AIndex] := (FNext[AIndex] + 1) mod FMaxPointsPerBody;
  end;
  FTrajectories[AIndex].Points[LSlot] := APoint;
end;

procedure TTrajectoryHistory.PruneOldPoints(const AIndex: Integer;
  const ACurrentTimeDays, AHistoryDays: Double);
var
  LOldest: Integer;
begin
  while FCounts[AIndex] > 1 do
  begin
    LOldest := FNext[AIndex];
    if ACurrentTimeDays - FTrajectories[AIndex].Points[LOldest].TimeDays <=
      AHistoryDays then
      Break;
    FNext[AIndex] := (FNext[AIndex] + 1) mod FMaxPointsPerBody;
    Dec(FCounts[AIndex]);
  end;
end;

procedure TTrajectoryHistory.Trim(const ACurrentTimeDays,
  AHistoryDays: Double);
var
  I: Integer;
begin
  for I := 0 to High(FTrajectories) do
    PruneOldPoints(I, ACurrentTimeDays, AHistoryDays);
end;

function TTrajectoryHistory.PointAt(const AIndex,
  ALogicalIndex: Integer): TTrajectoryPoint;
var
  LSlot: Integer;
begin
  LSlot := (FNext[AIndex] + ALogicalIndex) mod FMaxPointsPerBody;
  Result := FTrajectories[AIndex].Points[LSlot];
end;

procedure TTrajectoryHistory.Initialize(const AState: TSystemState);
var
  I: Integer;
  P: TTrajectoryPoint;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  FMaxPointsPerBody := Max(2, MaxTotalPoints div Max(1, AState.BodyCount));
  SetLength(FTrajectories, AState.BodyCount);
  SetLength(FCounts, AState.BodyCount);
  SetLength(FNext, AState.BodyCount);

  for I := 0 to AState.BodyCount - 1 do
  begin
    FTrajectories[I].BodyId := AState.BodyInfo[I].Id;
    SetLength(FTrajectories[I].Points, FMaxPointsPerBody);
    FCounts[I] := 1;
    FNext[I] := 0;
    P.TimeDays := AState.TimeDays;
    P.XAU := AState.PositionXAU[I];
    P.YAU := AState.PositionYAU[I];
    P.ZAU := AState.PositionZAU[I];
    FTrajectories[I].Points[0] := P;
  end;
end;

procedure TTrajectoryHistory.AddState(const AState: TSystemState;
  const AHistoryDays, ADistanceAU: Double);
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

    if FCounts[J] = 0 then
      AppendPoint(J, P)
    else
    begin
      LLastIndex := FCounts[J] - 1;
      LastPoint := PointAt(J, LLastIndex);
      DX := P.XAU - LastPoint.XAU;
      DY := P.YAU - LastPoint.YAU;
      DZ := P.ZAU - LastPoint.ZAU;
      DistanceSquared := Sqr(DX) + Sqr(DY) + Sqr(DZ);
      DeviationSquared := 0.0;

      if FCounts[J] >= 2 then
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

    PruneOldPoints(J, AState.TimeDays, AHistoryDays);
  end;
end;

function TTrajectoryHistory.GetSnapshot: TTrajectorySnapshot;
var
  I, J: Integer;
begin
  SetLength(Result, Length(FTrajectories));
  for I := 0 to High(FTrajectories) do
  begin
    Result[I].BodyId := FTrajectories[I].BodyId;
    SetLength(Result[I].Points, FCounts[I]);
    for J := 0 to FCounts[I] - 1 do
      Result[I].Points[J] := PointAt(I, J);
  end;
end;

procedure TTrajectoryHistory.RestoreSnapshot(
  const ASnapshot: TTrajectorySnapshot; const AState: TSystemState;
  const AHistoryDays: Double);
var
  I, J, K: Integer;
  LFound: Boolean;
  P: TTrajectoryPoint;
begin
  if AState = nil then
  begin
    FTrajectories := nil;
    FCounts := nil;
    FNext := nil;
    Exit;
  end;

  Initialize(AState);
  for I := 0 to AState.BodyCount - 1 do
  begin
    LFound := False;
    for J := 0 to High(ASnapshot) do
      if ASnapshot[J].BodyId = AState.BodyInfo[I].Id then
      begin
        FCounts[I] := 0;
        FNext[I] := 0;
        for K := 0 to High(ASnapshot[J].Points) do
        begin
          P := ASnapshot[J].Points[K];
          if (P.TimeDays <= AState.TimeDays) and
             (AState.TimeDays - P.TimeDays <= AHistoryDays) then
            AppendPoint(I, P);
        end;
        LFound := True;
        Break;
      end;

    if not LFound or (FCounts[I] = 0) then
    begin
      FCounts[I] := 1;
      FNext[I] := 0;
      FTrajectories[I].Points[0].TimeDays := AState.TimeDays;
      FTrajectories[I].Points[0].XAU := AState.PositionXAU[I];
      FTrajectories[I].Points[0].YAU := AState.PositionYAU[I];
      FTrajectories[I].Points[0].ZAU := AState.PositionZAU[I];
    end;
  end;
end;

end.
