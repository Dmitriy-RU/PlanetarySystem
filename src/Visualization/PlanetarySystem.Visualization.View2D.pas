unit PlanetarySystem.Visualization.View2D;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Controls,
  Vcl.Graphics,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Trajectories;

type
  TBodySelectedEvent = procedure(Sender: TObject; ABodyIndex: Integer) of object;
  TWorkspaceContextEvent = procedure(Sender: TObject; X, Y: Integer) of object;
  TWorkspaceClickEvent = procedure(Sender: TObject; AWorldX, AWorldY: Double) of object;

  TOrbitDisplayMode = (odmAll, odmSelected, odmHidden);

  TOrbitPath = record
    Points: TArray<TVector3D>;
    Periapsis: TVector3D;
    Apoapsis: TVector3D;
    HasApoapsis: Boolean;
  end;

  TBodyVisibilitySetting = record
    BodyId: TBodyId;
    Visible: Boolean;
  end;

  TSystemViewSettings = record
    CameraX: Double;
    CameraY: Double;
    Zoom: Double;
    ReferenceBodyId: TBodyId;
    OrbitDisplayMode: TOrbitDisplayMode;
    ShowSatelliteOrbitPaths: Boolean;
    ShowApsisMarkers: Boolean;
    BodyVisibility: TArray<TBodyVisibilitySetting>;
  end;

  TSystemView = class(TCustomControl)
  private
    FBodyInfo: TArray<TBodyInfo>;
    FPositionX: TArray<TDistanceAU>;
    FPositionY: TArray<TDistanceAU>;
    FTrajectories: TTrajectorySnapshot;
    FOrbitPaths: TArray<TOrbitPath>;
    FOrbitDisplayMode: TOrbitDisplayMode;
    FShowSatelliteOrbitPaths: Boolean;
    FShowApsisMarkers: Boolean;
    FCurrentTimeDays: Double;
    FHistoryDays: Double;
    FCameraX: Double;
    FCameraY: Double;
    FZoom: Double;
    FDragging: Boolean;
    FDragMoved: Boolean;
    FMouseDownPoint: TPoint;
    FSelectedBodyIndex: Integer;
    FReferenceBodyIndex: Integer;
    FReferenceBodyId: TBodyId;
    FReferenceTrajectoryIndex: Integer;
    FBodyVisible: TArray<Boolean>;
    FOnBodySelected: TBodySelectedEvent;
    FOnWorkspaceContextMenu: TWorkspaceContextEvent;
    FOnWorkspaceClick: TWorkspaceClickEvent;
    FLastMouse: TPoint;
    FPlacementMode: Boolean;
    FPlacementPreviewVisible: Boolean;
    FPlacementWorldX: Double;
    FPlacementWorldY: Double;
    FHillOverlayBodyIndex: Integer;
    FHillOverlayRadiusAU: Double;
    procedure ScreenToWorld(const X, Y: Integer; out AX, AY: Double);
    function ReferencePositionAtTime(const ATimeDays: Double;
      out AX, AY: Double): Boolean;
    function WorldToScreen(const AX, AY: Double): TPoint;
    function BodyColor(const AKind: TBodyKind): TColor;
    function BodySize(const AKind: TBodyKind): Integer;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure UpdateState(const AState: TSystemState;
      const ATrajectories: TTrajectorySnapshot;
      const AHistoryDays: Double);
    procedure ResetCamera;
    procedure CaptureSettings(out ASettings: TSystemViewSettings);
    procedure ApplySettings(const ASettings: TSystemViewSettings);
    procedure SetPlacementMode(const AEnabled: Boolean);
    procedure SetOrbitDisplayMode(const AMode: TOrbitDisplayMode);
    procedure SetSatelliteOrbitPathsVisible(const AVisible: Boolean);
    procedure SetApsisMarkersVisible(const AVisible: Boolean);
    procedure SetHillRadiusOverlay(const ABodyIndex: Integer;
      const ARadiusAU: Double);
    procedure SetReferenceBodyIndex(const ABodyIndex: Integer);
    procedure SelectBodyByIndex(const ABodyIndex: Integer);
    procedure SetBodyVisible(const ABodyIndex: Integer; const AVisible: Boolean);
    function IsBodyVisible(const ABodyIndex: Integer): Boolean;
    function BodyIndexAt(const X, Y: Integer): Integer;
    property OnWorkspaceClick: TWorkspaceClickEvent
      read FOnWorkspaceClick write FOnWorkspaceClick;
    property OnBodySelected: TBodySelectedEvent read FOnBodySelected write FOnBodySelected;
    property OnWorkspaceContextMenu: TWorkspaceContextEvent
      read FOnWorkspaceContextMenu write FOnWorkspaceContextMenu;
  end;

implementation

uses
  System.Math,
  Winapi.Windows;

constructor TSystemView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csDoubleClicks];
  DoubleBuffered := True;
  Color := clBlack;
  ParentColor := False;
  TabStop := True;
  FZoom := 180.0;
  FSelectedBodyIndex := -1;
  FReferenceBodyIndex := -1;
  FReferenceBodyId := 0;
  FReferenceTrajectoryIndex := -1;
  FCameraX := 0.0;
  FCameraY := 0.0;
  FPlacementMode := False;
  FPlacementPreviewVisible := False;
  FOrbitDisplayMode := odmHidden;
  FShowSatelliteOrbitPaths := True;
  FShowApsisMarkers := True;
  FHillOverlayBodyIndex := -1;
  FHillOverlayRadiusAU := 0.0;
  Cursor := crCross;
end;

procedure TSystemView.SelectBodyByIndex(const ABodyIndex: Integer);
var
  P: TPoint;
  TargetX, TargetY: Integer;
  TargetXValue, TargetYValue: Double;
begin
  if (ABodyIndex < 0) or (ABodyIndex >= Length(FBodyInfo)) then
    Exit;

  FSelectedBodyIndex := ABodyIndex;
  ReferencePositionAtTime(FCurrentTimeDays, TargetXValue, TargetYValue);
  P := WorldToScreen(FPositionX[ABodyIndex] - TargetXValue,
    FPositionY[ABodyIndex] - TargetYValue);
  TargetX := P.X;
  TargetY := P.Y;

  if P.X < 20 then TargetX := 20
  else if P.X > ClientWidth - 20 then TargetX := ClientWidth - 20;
  if P.Y < 20 then TargetY := 20
  else if P.Y > ClientHeight - 20 then TargetY := ClientHeight - 20;

  if (TargetX <> P.X) or (TargetY <> P.Y) then
  begin
    FCameraX := FCameraX + (P.X - TargetX) / FZoom;
    FCameraY := FCameraY - (P.Y - TargetY) / FZoom;
  end;
  Invalidate;
end;

procedure TSystemView.CaptureSettings(out ASettings: TSystemViewSettings);
var
  I: Integer;
begin
  ASettings.CameraX := FCameraX;
  ASettings.CameraY := FCameraY;
  ASettings.Zoom := FZoom;
  ASettings.ReferenceBodyId := FReferenceBodyId;
  ASettings.OrbitDisplayMode := FOrbitDisplayMode;
  ASettings.ShowSatelliteOrbitPaths := FShowSatelliteOrbitPaths;
  ASettings.ShowApsisMarkers := FShowApsisMarkers;
  SetLength(ASettings.BodyVisibility, Length(FBodyInfo));
  for I := 0 to High(FBodyInfo) do
  begin
    ASettings.BodyVisibility[I].BodyId := FBodyInfo[I].Id;
    ASettings.BodyVisibility[I].Visible := IsBodyVisible(I);
  end;
end;

procedure TSystemView.ApplySettings(const ASettings: TSystemViewSettings);
var
  I, J: Integer;
  ReferenceId: TBodyId;
begin
  if not IsNan(ASettings.CameraX) and not IsInfinite(ASettings.CameraX) then
    FCameraX := ASettings.CameraX;
  if not IsNan(ASettings.CameraY) and not IsInfinite(ASettings.CameraY) then
    FCameraY := ASettings.CameraY;
  if not IsNan(ASettings.Zoom) and not IsInfinite(ASettings.Zoom) and
     (ASettings.Zoom > 0.000001) and (ASettings.Zoom < 1.0E12) then
    FZoom := ASettings.Zoom;

  FOrbitDisplayMode := ASettings.OrbitDisplayMode;
  FShowSatelliteOrbitPaths := ASettings.ShowSatelliteOrbitPaths;
  FShowApsisMarkers := ASettings.ShowApsisMarkers;

  for I := 0 to High(FBodyVisible) do
  begin
    FBodyVisible[I] := True;
    for J := 0 to High(ASettings.BodyVisibility) do
      if ASettings.BodyVisibility[J].BodyId = FBodyInfo[I].Id then
      begin
        FBodyVisible[I] := ASettings.BodyVisibility[J].Visible;
        Break;
      end;
  end;

  ReferenceId := ASettings.ReferenceBodyId;
  if ReferenceId = 0 then
  begin
    FReferenceBodyIndex := -1;
    FReferenceBodyId := 0;
  end
  else
    for I := 0 to High(FBodyInfo) do
      if FBodyInfo[I].Id = ReferenceId then
      begin
        FReferenceBodyIndex := I;
        FReferenceBodyId := ReferenceId;
        Break;
      end;

  FReferenceTrajectoryIndex := -1;
  if FReferenceBodyIndex >= 0 then
    for I := 0 to High(FTrajectories) do
      if FTrajectories[I].BodyId = FBodyInfo[FReferenceBodyIndex].Id then
      begin
        FReferenceTrajectoryIndex := I;
        Break;
      end;

  Invalidate;
end;

procedure TSystemView.SetPlacementMode(const AEnabled: Boolean);
begin
  FPlacementMode := AEnabled;
  FPlacementPreviewVisible := False;
  if not AEnabled then
  begin
    FHillOverlayBodyIndex := -1;
    FHillOverlayRadiusAU := 0.0;
  end;
  if AEnabled then
    Cursor := crCross
  else if not FDragging then
    Cursor := crCross;
  Invalidate;
end;

procedure TSystemView.SetOrbitDisplayMode(const AMode: TOrbitDisplayMode);
begin
  FOrbitDisplayMode := AMode;
  Invalidate;
end;

procedure TSystemView.SetSatelliteOrbitPathsVisible(const AVisible: Boolean);
begin
  FShowSatelliteOrbitPaths := AVisible;
  Invalidate;
end;

procedure TSystemView.SetApsisMarkersVisible(const AVisible: Boolean);
begin
  FShowApsisMarkers := AVisible;
  Invalidate;
end;

procedure TSystemView.SetHillRadiusOverlay(const ABodyIndex: Integer;
  const ARadiusAU: Double);
begin
  if (ABodyIndex >= 0) and (ABodyIndex < Length(FBodyInfo)) and
     (ARadiusAU > 0.0) and not IsNan(ARadiusAU) and
     not IsInfinite(ARadiusAU) then
  begin
    FHillOverlayBodyIndex := ABodyIndex;
    FHillOverlayRadiusAU := ARadiusAU;
  end
  else
  begin
    FHillOverlayBodyIndex := -1;
    FHillOverlayRadiusAU := 0.0;
  end;
  Invalidate;
end;

procedure TSystemView.ResetCamera;
begin
  FCameraX := 0.0;
  FCameraY := 0.0;
  if (FReferenceBodyIndex >= 0) and
     (FReferenceBodyIndex < Length(FBodyInfo)) and
     (FBodyInfo[FReferenceBodyIndex].Kind <> bkStar) then
    FZoom := 100000.0
  else
    FZoom := 180.0;
  Invalidate;
end;

procedure TSystemView.SetReferenceBodyIndex(const ABodyIndex: Integer);
var
  I: Integer;
begin
  if (ABodyIndex < 0) or (ABodyIndex >= Length(FBodyInfo)) then
    Exit;
  FReferenceBodyIndex := ABodyIndex;
  FReferenceBodyId := FBodyInfo[ABodyIndex].Id;
  FReferenceTrajectoryIndex := -1;
  for I := 0 to High(FTrajectories) do
    if FTrajectories[I].BodyId = FReferenceBodyId then
    begin
      FReferenceTrajectoryIndex := I;
      Break;
    end;
  ResetCamera;
end;

procedure TSystemView.SetBodyVisible(const ABodyIndex: Integer;
  const AVisible: Boolean);
begin
  if (ABodyIndex < 0) or (ABodyIndex >= Length(FBodyVisible)) then
    Exit;
  FBodyVisible[ABodyIndex] := AVisible;
  Invalidate;
end;

function TSystemView.IsBodyVisible(const ABodyIndex: Integer): Boolean;
begin
  Result := (ABodyIndex >= 0) and
    (ABodyIndex < Length(FBodyVisible)) and FBodyVisible[ABodyIndex];
end;

function TSystemView.BodyIndexAt(const X, Y: Integer): Integer;
var
  I, DistanceSquared, BestDistanceSquared: Integer;
  BodyPoint: TPoint;
  ReferenceX, ReferenceY: Double;
begin
  Result := -1;
  ReferencePositionAtTime(FCurrentTimeDays, ReferenceX, ReferenceY);
  BestDistanceSquared := Sqr(12);
  for I := 0 to High(FBodyInfo) do
  begin
    if not IsBodyVisible(I) then
      Continue;
    BodyPoint := WorldToScreen(FPositionX[I] - ReferenceX,
      FPositionY[I] - ReferenceY);
    DistanceSquared := Sqr(BodyPoint.X - X) + Sqr(BodyPoint.Y - Y);
    if DistanceSquared <= BestDistanceSquared then
    begin
      BestDistanceSquared := DistanceSquared;
      Result := I;
    end;
  end;
end;

function BuildOrbitPath(const AState: TSystemState;
  const ACentralIndex, AOrbitingIndex: Integer): TOrbitPath;
var
  RX, RY, RZ, VX, VY, VZ: Double;
  HX, HY, HZ, H, EX, EY, EZ, E: Double;
  PX, PY, PZ, QX, QY, QZ: Double;
  Mu, P, R, Radius, Nu, NuLimit, Denominator, Angle: Double;
  CentralX, CentralY, CentralZ: Double;
  I, Count: Integer;
begin
  Result.Points := nil;
  if (AState = nil) or (ACentralIndex < 0) or
     (AOrbitingIndex < 0) or (ACentralIndex >= AState.BodyCount) or
     (AOrbitingIndex >= AState.BodyCount) then
    Exit;

  RX := AState.PositionXAU[AOrbitingIndex] -
    AState.PositionXAU[ACentralIndex];
  RY := AState.PositionYAU[AOrbitingIndex] -
    AState.PositionYAU[ACentralIndex];
  RZ := AState.PositionZAU[AOrbitingIndex] -
    AState.PositionZAU[ACentralIndex];
  VX := AState.VelocityXAUPerDay[AOrbitingIndex] -
    AState.VelocityXAUPerDay[ACentralIndex];
  VY := AState.VelocityYAUPerDay[AOrbitingIndex] -
    AState.VelocityYAUPerDay[ACentralIndex];
  VZ := AState.VelocityZAUPerDay[AOrbitingIndex] -
    AState.VelocityZAUPerDay[ACentralIndex];

  Mu := GravitationalConstantAU3PerSolarMassDay2 *
    (AState.MassSolar[ACentralIndex] + AState.MassSolar[AOrbitingIndex]);
  if (Mu <= 0.0) or IsNan(Mu) or IsInfinite(Mu) then
    Exit;

  R := Sqrt(RX * RX + RY * RY + RZ * RZ);
  if (R <= 0.0) or IsNan(R) or IsInfinite(R) then
    Exit;

  HX := RY * VZ - RZ * VY;
  HY := RZ * VX - RX * VZ;
  HZ := RX * VY - RY * VX;
  H := Sqrt(HX * HX + HY * HY + HZ * HZ);
  if (H <= 0.0) or IsNan(H) or IsInfinite(H) then
    Exit;

  EX := (VY * HZ - VZ * HY) / Mu - RX / R;
  EY := (VZ * HX - VX * HZ) / Mu - RY / R;
  EZ := (VX * HY - VY * HX) / Mu - RZ / R;
  E := Sqrt(EX * EX + EY * EY + EZ * EZ);
  if IsNan(E) or IsInfinite(E) then
    Exit;

  if E > 1.0E-10 then
  begin
    PX := EX / E;
    PY := EY / E;
    PZ := EZ / E;
  end
  else
  begin
    PX := RX / R;
    PY := RY / R;
    PZ := RZ / R;
  end;

  QX := (HY * PZ - HZ * PY) / H;
  QY := (HZ * PX - HX * PZ) / H;
  QZ := (HX * PY - HY * PX) / H;
  P := H * H / Mu;
  if (P <= 0.0) or IsNan(P) or IsInfinite(P) then
    Exit;

  CentralX := AState.PositionXAU[ACentralIndex];
  CentralY := AState.PositionYAU[ACentralIndex];
  CentralZ := AState.PositionZAU[ACentralIndex];

  if E < 1.0 then
    Count := 181
  else
    Count := 161;
  SetLength(Result.Points, Count);

  Result.Periapsis.X := CentralX + PX * P / (1.0 + E);
  Result.Periapsis.Y := CentralY + PY * P / (1.0 + E);
  Result.Periapsis.Z := CentralZ + PZ * P / (1.0 + E);
  Result.HasApoapsis := E < 1.0;
  if Result.HasApoapsis then
  begin
    Result.Apoapsis.X := CentralX - PX * P / (1.0 - E);
    Result.Apoapsis.Y := CentralY - PY * P / (1.0 - E);
    Result.Apoapsis.Z := CentralZ - PZ * P / (1.0 - E);
  end;

  if E >= 1.0 then
    NuLimit := ArcCos(-1.0 / E) - 0.01;

  for I := 0 to Count - 1 do
  begin
    if E < 1.0 then
      Nu := 2.0 * Pi * I / (Count - 1)
    else
      Nu := -NuLimit + 2.0 * NuLimit * I / (Count - 1);
    Denominator := 1.0 + E * Cos(Nu);
    if Denominator <= 0.0 then
    begin
      Result.Points := nil;
      Exit;
    end;
    Radius := P / Denominator;
    Angle := Radius * Cos(Nu);
    Result.Points[I].X := CentralX + PX * Angle + QX * Radius * Sin(Nu);
    Result.Points[I].Y := CentralY + PY * Angle + QY * Radius * Sin(Nu);
    Result.Points[I].Z := CentralZ + PZ * Angle + QZ * Radius * Sin(Nu);
  end;
end;

procedure TSystemView.UpdateState(const AState: TSystemState;
  const ATrajectories: TTrajectorySnapshot; const AHistoryDays: Double);
var
  I, J, CentralIndex: Integer;
  PreviousBodyInfo: TArray<TBodyInfo>;
  PreviousBodyVisible: TArray<Boolean>;
begin
  if AState = nil then
    Exit;
  PreviousBodyInfo := Copy(FBodyInfo, 0, Length(FBodyInfo));
  PreviousBodyVisible := Copy(FBodyVisible, 0, Length(FBodyVisible));
  FBodyInfo := Copy(AState.BodyInfo, 0, Length(AState.BodyInfo));
  SetLength(FBodyVisible, AState.BodyCount);
  for I := 0 to AState.BodyCount - 1 do
  begin
    FBodyVisible[I] := True;
    for J := 0 to High(PreviousBodyInfo) do
      if (J < Length(PreviousBodyVisible)) and
         (PreviousBodyInfo[J].Id = FBodyInfo[I].Id) then
      begin
        FBodyVisible[I] := PreviousBodyVisible[J];
        Break;
      end;
  end;
  begin
    SetLength(FOrbitPaths, AState.BodyCount);
    for I := 0 to AState.BodyCount - 1 do
    begin
      CentralIndex := -1;
      if AState.BodyInfo[I].ParentBodyId <> 0 then
      begin
        for CentralIndex := 0 to AState.BodyCount - 1 do
          if AState.BodyInfo[CentralIndex].Id = AState.BodyInfo[I].ParentBodyId then
            Break;
        if CentralIndex >= AState.BodyCount then
          CentralIndex := -1
        else if AState.BodyInfo[CentralIndex].Id <>
          AState.BodyInfo[I].ParentBodyId then
          CentralIndex := -1;
      end
      else if AState.BodyInfo[I].Kind <> bkStar then
      begin
        for CentralIndex := 0 to AState.BodyCount - 1 do
          if AState.BodyInfo[CentralIndex].Kind = bkStar then
            Break;
        if CentralIndex >= AState.BodyCount then
          CentralIndex := -1;
      end;
      if (CentralIndex >= 0) and (CentralIndex <> I) then
        FOrbitPaths[I] := BuildOrbitPath(AState, CentralIndex, I)
      else
      begin
        FOrbitPaths[I].Points := nil;
        FOrbitPaths[I].HasApoapsis := False;
      end;
    end;
  end;
  FPositionX := Copy(AState.PositionXAU, 0, Length(AState.PositionXAU));
  FPositionY := Copy(AState.PositionYAU, 0, Length(AState.PositionYAU));
  FTrajectories := Copy(ATrajectories, 0, Length(ATrajectories));
  FReferenceBodyIndex := -1;
  if FReferenceBodyId <> 0 then
    for I := 0 to AState.BodyCount - 1 do
      if AState.BodyInfo[I].Id = FReferenceBodyId then
      begin
        FReferenceBodyIndex := I;
        Break;
      end;
  if FReferenceBodyIndex < 0 then
    for I := 0 to AState.BodyCount - 1 do
      if AState.BodyInfo[I].Kind = bkStar then
      begin
        FReferenceBodyIndex := I;
        Break;
      end;
  if FReferenceBodyIndex >= 0 then
    FReferenceBodyId := AState.BodyInfo[FReferenceBodyIndex].Id
  else
    FReferenceBodyId := 0;
  FReferenceTrajectoryIndex := -1;
  if FReferenceBodyIndex >= 0 then
    for I := 0 to High(FTrajectories) do
      if FTrajectories[I].BodyId = FBodyInfo[FReferenceBodyIndex].Id then
      begin
        FReferenceTrajectoryIndex := I;
        Break;
      end;
  FCurrentTimeDays := AState.TimeDays;
  FHistoryDays := AHistoryDays;
  Invalidate;
end;

function TSystemView.ReferencePositionAtTime(const ATimeDays: Double;
  out AX, AY: Double): Boolean;
var
  Points: TArray<TTrajectoryPoint>;
  LowIndex, HighIndex, MidIndex: Integer;
  Ratio, DeltaTime: Double;
begin
  Result := False;
  AX := 0.0;
  AY := 0.0;
  if (FReferenceBodyIndex < 0) or
     (FReferenceBodyIndex >= Length(FPositionX)) then
    Exit;

  AX := FPositionX[FReferenceBodyIndex];
  AY := FPositionY[FReferenceBodyIndex];
  Result := True;

  if (FReferenceTrajectoryIndex < 0) or
     (FReferenceTrajectoryIndex >= Length(FTrajectories)) then
    Exit;
  Points := FTrajectories[FReferenceTrajectoryIndex].Points;
  if Length(Points) = 0 then
    Exit;
  if ATimeDays <= Points[0].TimeDays then
  begin
    AX := Points[0].XAU;
    AY := Points[0].YAU;
    Exit;
  end;
  // The adaptive recorder may omit the latest integration steps. Never
  // freeze the reference frame at the last recorded point: interpolate the
  // unrecorded tail up to the exact current state.
  if ATimeDays >= FCurrentTimeDays then
  begin
    AX := FPositionX[FReferenceBodyIndex];
    AY := FPositionY[FReferenceBodyIndex];
    Exit;
  end;
  if ATimeDays >= Points[High(Points)].TimeDays then
  begin
    DeltaTime := FCurrentTimeDays - Points[High(Points)].TimeDays;
    if DeltaTime > 0.0 then
    begin
      Ratio := (ATimeDays - Points[High(Points)].TimeDays) / DeltaTime;
      AX := Points[High(Points)].XAU +
        Ratio * (FPositionX[FReferenceBodyIndex] -
          Points[High(Points)].XAU);
      AY := Points[High(Points)].YAU +
        Ratio * (FPositionY[FReferenceBodyIndex] -
          Points[High(Points)].YAU);
    end
    else
    begin
      AX := FPositionX[FReferenceBodyIndex];
      AY := FPositionY[FReferenceBodyIndex];
    end;
    Exit;
  end;

  LowIndex := 0;
  HighIndex := High(Points);
  while HighIndex - LowIndex > 1 do
  begin
    MidIndex := (LowIndex + HighIndex) div 2;
    if Points[MidIndex].TimeDays <= ATimeDays then
      LowIndex := MidIndex
    else
      HighIndex := MidIndex;
  end;

  DeltaTime := Points[HighIndex].TimeDays - Points[LowIndex].TimeDays;
  if DeltaTime <= 0.0 then
    Exit;
  Ratio := (ATimeDays - Points[LowIndex].TimeDays) / DeltaTime;
  AX := Points[LowIndex].XAU +
    Ratio * (Points[HighIndex].XAU - Points[LowIndex].XAU);
  AY := Points[LowIndex].YAU +
    Ratio * (Points[HighIndex].YAU - Points[LowIndex].YAU);
end;

procedure TSystemView.ScreenToWorld(const X, Y: Integer; out AX, AY: Double);
var
  ReferenceX, ReferenceY: Double;
begin
  ReferencePositionAtTime(FCurrentTimeDays, ReferenceX, ReferenceY);
  AX := ReferenceX + FCameraX + (X - ClientWidth * 0.5) / FZoom;
  AY := ReferenceY + FCameraY - (Y - ClientHeight * 0.5) / FZoom;
end;

function TSystemView.WorldToScreen(const AX, AY: Double): TPoint;
var
  SX, SY: Double;
begin
  SX := ClientWidth * 0.5 + (AX - FCameraX) * FZoom;
  SY := ClientHeight * 0.5 - (AY - FCameraY) * FZoom;

  if IsNan(SX) or IsInfinite(SX) then
    SX := 0.0;
  if IsNan(SY) or IsInfinite(SY) then
    SY := 0.0;

  SX := EnsureRange(SX, -1000000.0, 1000000.0);
  SY := EnsureRange(SY, -1000000.0, 1000000.0);
  Result := Point(Round(SX), Round(SY));
end;

function TSystemView.BodyColor(const AKind: TBodyKind): TColor;
begin
  case AKind of
    bkStar: Result := RGB(255, 218, 90);
    bkPlanet: Result := RGB(100, 175, 255);
    bkDwarfPlanet: Result := RGB(160, 190, 220);
    bkNaturalSatellite: Result := RGB(190, 190, 190);
    bkAsteroid: Result := RGB(180, 145, 105);
    bkComet: Result := RGB(110, 230, 220);
  else
    Result := clWhite;
  end;
end;

function TSystemView.BodySize(const AKind: TBodyKind): Integer;
begin
  case AKind of
    bkStar: Result := 9;
    bkPlanet: Result := 5;
    bkDwarfPlanet: Result := 4;
    bkNaturalSatellite: Result := 3;
    bkAsteroid, bkComet: Result := 2;
  else
    Result := 3;
  end;
end;

procedure TSystemView.Paint;
var
  I, J, K, LBodyIndex, LCount, LSize, LStartIndex, LTargetIndex,
    LPointCount: Integer;
  LPoints: TArray<TPoint>;
  LCenter: TPoint;
  LColor: TColor;
  LScaleAU, LCutoffTime, LRatio: Double;
  LBoundaryPoint: TTrajectoryPoint;
  LScalePixels: Integer;
  LScaleLabel: string;
  LReferenceX, LReferenceY: Double;
  LOrbitIndex: Integer;
  LOrbitPoints: TArray<TPoint>;
begin
  Canvas.Brush.Color := clBlack;
  ReferencePositionAtTime(FCurrentTimeDays, LReferenceX, LReferenceY);
  Canvas.FillRect(ClientRect);

  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := RGB(45, 55, 70);
  LCenter := WorldToScreen(0.0, 0.0);
  if (LCenter.X >= 0) and (LCenter.X < ClientWidth) then
  begin
    Canvas.MoveTo(LCenter.X, 0);
    Canvas.LineTo(LCenter.X, ClientHeight);
  end;
  if (LCenter.Y >= 0) and (LCenter.Y < ClientHeight) then
  begin
    Canvas.MoveTo(0, LCenter.Y);
    Canvas.LineTo(ClientWidth, LCenter.Y);
  end;

  if FOrbitDisplayMode <> odmHidden then
    for I := 0 to High(FOrbitPaths) do
    begin
      if not IsBodyVisible(I) or (Length(FOrbitPaths[I].Points) < 2) then
        Continue;
      if (FBodyInfo[I].Kind = bkNaturalSatellite) and
         not FShowSatelliteOrbitPaths then
        Continue;
      if (FOrbitDisplayMode = odmSelected) and
         (I <> FSelectedBodyIndex) then
        Continue;
      SetLength(LOrbitPoints, Length(FOrbitPaths[I].Points));
      for J := 0 to High(FOrbitPaths[I].Points) do
        LOrbitPoints[J] := WorldToScreen(
          FOrbitPaths[I].Points[J].X - LReferenceX,
          FOrbitPaths[I].Points[J].Y - LReferenceY);

      if I = FSelectedBodyIndex then
      begin
        Canvas.Pen.Color := clYellow;
        Canvas.Pen.Width := 2;
        Canvas.Pen.Style := psSolid;
      end
      else
      begin
        Canvas.Pen.Color := BodyColor(FBodyInfo[I].Kind);
        Canvas.Pen.Width := 1;
        Canvas.Pen.Style := psDot;
      end;

      if FZoom > 10000.0 then
      begin
        for LOrbitIndex := 1 to High(LOrbitPoints) do
          if (LOrbitPoints[LOrbitIndex - 1].X >= 0) and
             (LOrbitPoints[LOrbitIndex - 1].X < ClientWidth) and
             (LOrbitPoints[LOrbitIndex - 1].Y >= 0) and
             (LOrbitPoints[LOrbitIndex - 1].Y < ClientHeight) and
             (LOrbitPoints[LOrbitIndex].X >= 0) and
             (LOrbitPoints[LOrbitIndex].X < ClientWidth) and
             (LOrbitPoints[LOrbitIndex].Y >= 0) and
             (LOrbitPoints[LOrbitIndex].Y < ClientHeight) then
          begin
            Canvas.MoveTo(LOrbitPoints[LOrbitIndex - 1].X,
              LOrbitPoints[LOrbitIndex - 1].Y);
            Canvas.LineTo(LOrbitPoints[LOrbitIndex].X,
              LOrbitPoints[LOrbitIndex].Y);
          end;
      end
      else
        Canvas.Polyline(LOrbitPoints);
    end;

  if FShowApsisMarkers and (FOrbitDisplayMode <> odmHidden) and
     (FSelectedBodyIndex >= 0) and
     (FSelectedBodyIndex < Length(FOrbitPaths)) and
     (Length(FOrbitPaths[FSelectedBodyIndex].Points) >= 2) and
     IsBodyVisible(FSelectedBodyIndex) and
     ((FBodyInfo[FSelectedBodyIndex].Kind <> bkNaturalSatellite) or
      FShowSatelliteOrbitPaths) then
  begin
    LCenter := WorldToScreen(
      FOrbitPaths[FSelectedBodyIndex].Periapsis.X - LReferenceX,
      FOrbitPaths[FSelectedBodyIndex].Periapsis.Y - LReferenceY);
    Canvas.Pen.Color := RGB(80, 255, 150);
    Canvas.Brush.Color := RGB(80, 255, 150);
    Canvas.Pen.Width := 1;
    Canvas.Ellipse(LCenter.X - 5, LCenter.Y - 5,
      LCenter.X + 6, LCenter.Y + 6);
    Canvas.Font.Color := RGB(120, 255, 175);
    Canvas.Font.Size := 8;
    Canvas.Brush.Style := bsClear;
    Canvas.TextOut(LCenter.X + 8, LCenter.Y - 14, 'Periapsis');

    if FOrbitPaths[FSelectedBodyIndex].HasApoapsis then
    begin
      LCenter := WorldToScreen(
        FOrbitPaths[FSelectedBodyIndex].Apoapsis.X - LReferenceX,
        FOrbitPaths[FSelectedBodyIndex].Apoapsis.Y - LReferenceY);
      Canvas.Pen.Color := RGB(255, 170, 90);
      Canvas.Brush.Color := RGB(255, 170, 90);
      Canvas.Ellipse(LCenter.X - 5, LCenter.Y - 5,
        LCenter.X + 6, LCenter.Y + 6);
      Canvas.Font.Color := RGB(255, 190, 120);
      Canvas.TextOut(LCenter.X + 8, LCenter.Y - 14, 'Apoapsis');
    end;
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Width := 1;
  end;

  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;

  LCutoffTime := FCurrentTimeDays - FHistoryDays;
  for I := 0 to High(FTrajectories) do
  begin
    LCount := Length(FTrajectories[I].Points);
    if LCount < 2 then
      Continue;
    LBodyIndex := -1;
    for J := 0 to High(FBodyInfo) do
      if FBodyInfo[J].Id = FTrajectories[I].BodyId then
      begin
        LBodyIndex := J;
        Break;
      end;
    if (LBodyIndex < 0) or not IsBodyVisible(LBodyIndex) then
      Continue;

    LStartIndex := 0;
    while (LStartIndex < LCount) and
      (FTrajectories[I].Points[LStartIndex].TimeDays < LCutoffTime) do
      Inc(LStartIndex);
    if LStartIndex >= LCount then
      Continue;

    if LStartIndex > 0 then
      LPointCount := LCount - LStartIndex + 1
    else
      LPointCount := LCount;
    if LPointCount < 2 then
      Continue;

    SetLength(LPoints, LPointCount);
    LTargetIndex := 0;
    if LStartIndex > 0 then
    begin
      LBoundaryPoint := FTrajectories[I].Points[LStartIndex - 1];
      LRatio := (LCutoffTime - LBoundaryPoint.TimeDays) /
        (FTrajectories[I].Points[LStartIndex].TimeDays -
         LBoundaryPoint.TimeDays);
      ReferencePositionAtTime(LCutoffTime, LReferenceX, LReferenceY);
      LPoints[0] := WorldToScreen(
        LBoundaryPoint.XAU + LRatio *
          (FTrajectories[I].Points[LStartIndex].XAU - LBoundaryPoint.XAU) -
          LReferenceX,
        LBoundaryPoint.YAU + LRatio *
          (FTrajectories[I].Points[LStartIndex].YAU - LBoundaryPoint.YAU) -
          LReferenceY);
      LTargetIndex := 1;
    end;
    for J := LStartIndex to LCount - 1 do
    begin
      ReferencePositionAtTime(FTrajectories[I].Points[J].TimeDays,
        LReferenceX, LReferenceY);
      LPoints[LTargetIndex] := WorldToScreen(
        FTrajectories[I].Points[J].XAU - LReferenceX,
        FTrajectories[I].Points[J].YAU - LReferenceY);
      Inc(LTargetIndex);
    end;

    if LBodyIndex = FSelectedBodyIndex then
    begin
      Canvas.Pen.Color := clYellow;
      Canvas.Pen.Width := 2;
    end
    else
    begin
      Canvas.Pen.Color := BodyColor(FBodyInfo[LBodyIndex].Kind);
      Canvas.Pen.Width := 1;
    end;
    if FZoom > 10000.0 then
    begin
      // At close-up zoom, distant trajectories can be undersampled in screen
      // space. Connecting those samples creates long false chords across the
      // local view. Draw only segments whose endpoints are inside the view.
      for K := 1 to High(LPoints) do
        if (LPoints[K - 1].X >= 0) and (LPoints[K - 1].X < ClientWidth) and
           (LPoints[K - 1].Y >= 0) and (LPoints[K - 1].Y < ClientHeight) and
           (LPoints[K].X >= 0) and (LPoints[K].X < ClientWidth) and
           (LPoints[K].Y >= 0) and (LPoints[K].Y < ClientHeight) then
        begin
          Canvas.MoveTo(LPoints[K - 1].X, LPoints[K - 1].Y);
          Canvas.LineTo(LPoints[K].X, LPoints[K].Y);
        end;
    end
    else
      Canvas.Polyline(LPoints);
  end;

  if (FHillOverlayBodyIndex >= 0) and
     (FHillOverlayBodyIndex < Length(FBodyInfo)) and
     (FHillOverlayRadiusAU > 0.0) then
  begin
    LCenter := WorldToScreen(
      FPositionX[FHillOverlayBodyIndex] - LReferenceX,
      FPositionY[FHillOverlayBodyIndex] - LReferenceY);
    if (FHillOverlayRadiusAU * FZoom > 1.0) and
       (FHillOverlayRadiusAU * FZoom < 1000000.0) then
    begin
      LScalePixels := Round(FHillOverlayRadiusAU * FZoom);
      Canvas.Pen.Color := RGB(255, 170, 70);
      Canvas.Pen.Width := 2;
      Canvas.Pen.Style := psDash;
      Canvas.Brush.Style := bsClear;
      Canvas.Ellipse(LCenter.X - LScalePixels, LCenter.Y - LScalePixels,
        LCenter.X + LScalePixels, LCenter.Y + LScalePixels);
      Canvas.Brush.Style := bsSolid;
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 1;
      Canvas.Font.Color := RGB(255, 190, 110);
      Canvas.Font.Size := 8;
      Canvas.TextOut(LCenter.X + LScalePixels + 5,
        LCenter.Y - 10, 'Hill radius');
    end;
  end;

  ReferencePositionAtTime(FCurrentTimeDays, LReferenceX, LReferenceY);
  for I := 0 to Length(FBodyInfo) - 1 do
  begin
    if not IsBodyVisible(I) then
      Continue;
    LCenter := WorldToScreen(FPositionX[I] - LReferenceX,
      FPositionY[I] - LReferenceY);
    LSize := BodySize(FBodyInfo[I].Kind);
    LColor := BodyColor(FBodyInfo[I].Kind);
    if (LCenter.X < -LSize) or (LCenter.X > ClientWidth + LSize) or
       (LCenter.Y < -LSize) or (LCenter.Y > ClientHeight + LSize) then
      Continue;

    Canvas.Pen.Color := LColor;
    Canvas.Brush.Color := LColor;
    Canvas.Ellipse(LCenter.X - LSize, LCenter.Y - LSize,
      LCenter.X + LSize + 1, LCenter.Y + LSize + 1);
    if I = FSelectedBodyIndex then
    begin
      Canvas.Brush.Style := bsClear;
      Canvas.Pen.Color := clYellow;
      Canvas.Pen.Width := 2;
      Canvas.Ellipse(LCenter.X - LSize - 5, LCenter.Y - LSize - 5,
        LCenter.X + LSize + 6, LCenter.Y + LSize + 6);
      Canvas.Brush.Style := bsSolid;
      Canvas.Pen.Width := 1;
    end;

    if (FBodyInfo[I].Name <> '') and (Length(FBodyInfo) <= 300) then
    begin
      Canvas.Font.Name := 'Segoe UI';
      Canvas.Font.Size := 9;
      Canvas.Font.Color := clWhite;
      Canvas.Brush.Style := bsClear;
      Canvas.TextOut(LCenter.X + LSize + 5, LCenter.Y - 8, FBodyInfo[I].Name);
      Canvas.Brush.Style := bsSolid;
    end;
  end;

  if FZoom > 0.0 then
  begin
    LScaleAU := Power(10.0, Floor(Log10(100.0 / FZoom)));
    LScalePixels := Round(LScaleAU * FZoom);
    if LScalePixels > 0 then
    begin
      LScaleLabel := FormatFloat('0.###', LScaleAU) + ' AU';
      Canvas.Pen.Color := clWhite;
      Canvas.MoveTo(18, ClientHeight - 24);
      Canvas.LineTo(18 + LScalePixels, ClientHeight - 24);
      Canvas.MoveTo(18, ClientHeight - 28);
      Canvas.LineTo(18, ClientHeight - 20);
      Canvas.MoveTo(18 + LScalePixels, ClientHeight - 28);
      Canvas.LineTo(18 + LScalePixels, ClientHeight - 20);
      Canvas.Font.Color := clWhite;
      Canvas.Font.Size := 8;
      Canvas.TextOut(18, ClientHeight - 43, LScaleLabel);
    end;
  end;

  if FPlacementMode and FPlacementPreviewVisible then
  begin
    LCenter := WorldToScreen(FPlacementWorldX - LReferenceX,
      FPlacementWorldY - LReferenceY);
    Canvas.Pen.Color := clAqua;
    Canvas.Pen.Width := 2;
    Canvas.Pen.Style := psDash;
    Canvas.Brush.Style := bsClear;
    Canvas.Ellipse(LCenter.X - 8, LCenter.Y - 8,
      LCenter.X + 9, LCenter.Y + 9);
    Canvas.MoveTo(LCenter.X - 13, LCenter.Y);
    Canvas.LineTo(LCenter.X + 14, LCenter.Y);
    Canvas.MoveTo(LCenter.X, LCenter.Y - 13);
    Canvas.LineTo(LCenter.X, LCenter.Y + 14);
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
  end;

  Canvas.Font.Color := RGB(150, 160, 175);
  Canvas.Font.Size := 8;
  Canvas.TextOut(12, 10, 'Left-drag: pan   Mouse wheel: zoom');
end;

procedure TSystemView.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited;
  if FPlacementMode and (Button = mbLeft) then
    Exit;
  if (Button = mbRight) and Assigned(FOnWorkspaceContextMenu) then
    FOnWorkspaceContextMenu(Self, X, Y);
  if Button = mbLeft then
  begin
    FDragging := True;
    FDragMoved := False;
    FMouseDownPoint := Point(X, Y);
    FLastMouse := Point(X, Y);
    MouseCapture := True;
    Cursor := crSizeAll;
  end;
end;

procedure TSystemView.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if FPlacementMode then
  begin
    ScreenToWorld(X, Y, FPlacementWorldX, FPlacementWorldY);
    FPlacementPreviewVisible := True;
    Invalidate;
    Exit;
  end;
  if FDragging then
  begin
    if (Abs(X - FMouseDownPoint.X) > 3) or
       (Abs(Y - FMouseDownPoint.Y) > 3) then
      FDragMoved := True;
    FCameraX := FCameraX - (X - FLastMouse.X) / FZoom;
    FCameraY := FCameraY + (Y - FLastMouse.Y) / FZoom;
    FLastMouse := Point(X, Y);
    Invalidate;
  end;
end;

procedure TSystemView.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  LBestIndex, LDistanceSquared, I: Integer;
  LBestDistanceSquared: Integer;
  LPoint: TPoint;
  WorldX, WorldY, ReferenceX, ReferenceY: Double;
begin
  inherited;
  if (Button = mbLeft) and FPlacementMode then
  begin
    FDragging := False;
    MouseCapture := False;
    ScreenToWorld(X, Y, WorldX, WorldY);
    FPlacementPreviewVisible := False;
    Invalidate;
    if Assigned(FOnWorkspaceClick) then
      FOnWorkspaceClick(Self, WorldX, WorldY);
    Exit;
  end;
  if Button = mbLeft then
  begin
    FDragging := False;
    MouseCapture := False;
    Cursor := crCross;
    if not FDragMoved then
    begin
      LBestIndex := -1;
      LBestDistanceSquared := 12 * 12;
      ReferencePositionAtTime(FCurrentTimeDays, ReferenceX, ReferenceY);
      for I := 0 to High(FBodyInfo) do
      begin
        LPoint := WorldToScreen(FPositionX[I] - ReferenceX,
          FPositionY[I] - ReferenceY);
        LDistanceSquared := Sqr(LPoint.X - X) + Sqr(LPoint.Y - Y);
        if LDistanceSquared <= LBestDistanceSquared then
        begin
          LBestDistanceSquared := LDistanceSquared;
          LBestIndex := I;
        end;
      end;
      if LBestIndex >= 0 then
      begin
        SelectBodyByIndex(LBestIndex);
        if Assigned(FOnBodySelected) then
          FOnBodySelected(Self, LBestIndex);
      end
      else if Assigned(FOnWorkspaceClick) then
      begin
        ReferencePositionAtTime(FCurrentTimeDays, WorldX, WorldY);
        WorldX := WorldX + FCameraX +
          (X - ClientWidth * 0.5) / FZoom;
        WorldY := WorldY + FCameraY -
          (Y - ClientHeight * 0.5) / FZoom;
        FOnWorkspaceClick(Self, WorldX, WorldY);
      end;
    end;
  end;
end;

function TSystemView.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  P: TPoint;
  WorldX, WorldY, NewZoom: Double;
begin
  P := ScreenToClient(MousePos);
  WorldX := FCameraX + (P.X - ClientWidth * 0.5) / FZoom;
  WorldY := FCameraY - (P.Y - ClientHeight * 0.5) / FZoom;

  if WheelDelta > 0 then
    NewZoom := FZoom * 1.2
  else
    NewZoom := FZoom / 1.2;
  FZoom := EnsureRange(NewZoom, 1.0, 200000.0);

  FCameraX := WorldX - (P.X - ClientWidth * 0.5) / FZoom;
  FCameraY := WorldY + (P.Y - ClientHeight * 0.5) / FZoom;
  Invalidate;
  Result := True;
end;

end.
