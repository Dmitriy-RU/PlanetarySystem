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
    MaxPointsPerBody = 1000000;
  private
    FTrajectories: TTrajectorySnapshot;
    FMaxPointsPerBody: Integer;
    procedure AppendPoint(var ATrajectory: TBodyTrajectory;
      const APoint: TTrajectoryPoint);
  public
    procedure Initialize(const AState: TSystemState);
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

procedure TTrajectoryHistory.AppendPoint(
  var ATrajectory: TBodyTrajectory; const APoint: TTrajectoryPoint);
var
  LCount: Integer;
begin
  LCount := Length(ATrajectory.Points);
  if LCount >= FMaxPointsPerBody then
  begin
    if LCount > 1 then
      Move(ATrajectory.Points[1], ATrajectory.Points[0],
        (LCount - 1) * SizeOf(TTrajectoryPoint));
    Dec(LCount);
    SetLength(ATrajectory.Points, LCount);
  end;
  SetLength(ATrajectory.Points, LCount + 1);
  ATrajectory.Points[LCount] := APoint;
end;

procedure TTrajectoryHistory.Initialize(const AState: TSystemState);
var
  I: Integer;
  P: TTrajectoryPoint;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');
  SetLength(FTrajectories, AState.BodyCount);
  FMaxPointsPerBody := Min(MaxPointsPerBody,
    Max(2, MaxTotalPoints div Max(1, AState.BodyCount)));
  for I := 0 to AState.BodyCount - 1 do
  begin
    FTrajectories[I].BodyId := AState.BodyInfo[I].Id;
    SetLength(FTrajectories[I].Points, 1);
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
  I, J: Integer;
  P, LastPoint, PreviousPoint: TTrajectoryPoint;
  DX, DY, DZ, DistanceSquared, LineLengthSquared, Projection: Double;
  ClosestX, ClosestY, ClosestZ, DeviationSquared, CurvatureTolerance: Double;
  LFound: Boolean;
  TempTrajectory: TBodyTrajectory;
begin
  if AState = nil then
    Exit;
  if Length(FTrajectories) <> AState.BodyCount then
    Initialize(AState);

  FMaxPointsPerBody := Min(MaxPointsPerBody,
    Max(2, MaxTotalPoints div Max(1, AState.BodyCount)));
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
    if J <> I then
    begin
      TempTrajectory := FTrajectories[I];
      FTrajectories[I] := FTrajectories[J];
      FTrajectories[J] := TempTrajectory;
    end;

    P.TimeDays := AState.TimeDays;
    P.XAU := AState.PositionXAU[I];
    P.YAU := AState.PositionYAU[I];
    P.ZAU := AState.PositionZAU[I];
    with FTrajectories[I] do
    begin
      if Length(Points) = 0 then
      begin
        AppendPoint(FTrajectories[I], P);
        Continue;
      end;

      LastPoint := Points[High(Points)];
      DX := P.XAU - LastPoint.XAU;
      DY := P.YAU - LastPoint.YAU;
      DZ := P.ZAU - LastPoint.ZAU;
      DistanceSquared := Sqr(DX) + Sqr(DY) + Sqr(DZ);

      if Length(Points) >= 2 then
      begin
        PreviousPoint := Points[High(Points) - 1];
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
        end
        else
          DeviationSquared := 0.0;
      end
      else
        DeviationSquared := 0.0;

      if (DistanceSquared >= Sqr(ADistanceAU)) or
         (DeviationSquared >= Sqr(CurvatureTolerance)) then
        AppendPoint(FTrajectories[I], P);

      while (Length(Points) > 1) and
        (P.TimeDays - Points[0].TimeDays > AHistoryDays) do
      begin
        if Length(Points) > 1 then
          Move(Points[1], Points[0],
            (Length(Points) - 1) * SizeOf(TTrajectoryPoint));
        SetLength(Points, Length(Points) - 1);
      end;
    end;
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
    Result[I].Points := Copy(FTrajectories[I].Points, 0,
      Length(FTrajectories[I].Points));
  end;
end;

procedure TTrajectoryHistory.RestoreSnapshot(
  const ASnapshot: TTrajectorySnapshot; const AState: TSystemState;
  const AHistoryDays: Double);
var
  I, J, K: Integer;
  LFound: Boolean;
begin
  FTrajectories := nil;
  if (AState = nil) or (Length(ASnapshot) = 0) then
  begin
    if AState <> nil then
      Initialize(AState);
    Exit;
  end;

  FMaxPointsPerBody := Min(MaxPointsPerBody,
    Max(2, MaxTotalPoints div Max(1, AState.BodyCount)));
  SetLength(FTrajectories, AState.BodyCount);
  for I := 0 to AState.BodyCount - 1 do
  begin
    FTrajectories[I].BodyId := AState.BodyInfo[I].Id;
    LFound := False;
    for J := 0 to High(ASnapshot) do
      if ASnapshot[J].BodyId = AState.BodyInfo[I].Id then
      begin
        FTrajectories[I].Points := Copy(ASnapshot[J].Points, 0,
          Length(ASnapshot[J].Points));
        LFound := True;
        Break;
      end;
    if not LFound or (Length(FTrajectories[I].Points) = 0) then
    begin
      SetLength(FTrajectories[I].Points, 1);
      FTrajectories[I].Points[0].TimeDays := AState.TimeDays;
      FTrajectories[I].Points[0].XAU := AState.PositionXAU[I];
      FTrajectories[I].Points[0].YAU := AState.PositionYAU[I];
      FTrajectories[I].Points[0].ZAU := AState.PositionZAU[I];
    end;
    K := 0;
    while (K < Length(FTrajectories[I].Points) - 1) and
      (AState.TimeDays - FTrajectories[I].Points[K].TimeDays > AHistoryDays) do
      Inc(K);
    if K > 0 then
    begin
      Move(FTrajectories[I].Points[K], FTrajectories[I].Points[0],
        (Length(FTrajectories[I].Points) - K) * SizeOf(TTrajectoryPoint));
      SetLength(FTrajectories[I].Points,
        Length(FTrajectories[I].Points) - K);
    end;
  end;
end;

end.
