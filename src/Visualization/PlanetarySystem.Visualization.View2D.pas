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

  TSystemView = class(TCustomControl)
  private
    FBodyInfo: TArray<TBodyInfo>;
    FPositionX: TArray<TDistanceAU>;
    FPositionY: TArray<TDistanceAU>;
    FTrajectories: TTrajectorySnapshot;
    FCurrentTimeDays: Double;
    FHistoryDays: Double;
    FCameraX: Double;
    FCameraY: Double;
    FZoom: Double;
    FDragging: Boolean;
    FDragMoved: Boolean;
    FMouseDownPoint: TPoint;
    FSelectedBodyIndex: Integer;
    FBodyVisible: TArray<Boolean>;
    FOnBodySelected: TBodySelectedEvent;
    FOnWorkspaceContextMenu: TWorkspaceContextEvent;
    FOnWorkspaceClick: TWorkspaceClickEvent;
    FLastMouse: TPoint;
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
  FCameraX := 0.0;
  FCameraY := 0.0;
  Cursor := crCross;
end;

procedure TSystemView.SelectBodyByIndex(const ABodyIndex: Integer);
var
  P: TPoint;
  TargetX, TargetY: Integer;
begin
  if (ABodyIndex < 0) or (ABodyIndex >= Length(FBodyInfo)) then
    Exit;

  FSelectedBodyIndex := ABodyIndex;
  P := WorldToScreen(FPositionX[ABodyIndex], FPositionY[ABodyIndex]);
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

procedure TSystemView.ResetCamera;
begin
  FCameraX := 0.0;
  FCameraY := 0.0;
  FZoom := 180.0;
  Invalidate;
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
begin
  Result := -1;
  BestDistanceSquared := Sqr(12);
  for I := 0 to High(FBodyInfo) do
  begin
    if not IsBodyVisible(I) then
      Continue;
    BodyPoint := WorldToScreen(FPositionX[I], FPositionY[I]);
    DistanceSquared := Sqr(BodyPoint.X - X) + Sqr(BodyPoint.Y - Y);
    if DistanceSquared <= BestDistanceSquared then
    begin
      BestDistanceSquared := DistanceSquared;
      Result := I;
    end;
  end;
end;

procedure TSystemView.UpdateState(const AState: TSystemState;
  const ATrajectories: TTrajectorySnapshot; const AHistoryDays: Double);
var
  I: Integer;
begin
  if AState = nil then
    Exit;
  if Length(FBodyVisible) <> AState.BodyCount then
  begin
    SetLength(FBodyVisible, AState.BodyCount);
    for I := 0 to High(FBodyVisible) do
      FBodyVisible[I] := True;
  end;
  FBodyInfo := Copy(AState.BodyInfo, 0, Length(AState.BodyInfo));
  FPositionX := Copy(AState.PositionXAU, 0, Length(AState.PositionXAU));
  FPositionY := Copy(AState.PositionYAU, 0, Length(AState.PositionYAU));
  FTrajectories := Copy(ATrajectories, 0, Length(ATrajectories));
  FCurrentTimeDays := AState.TimeDays;
  FHistoryDays := AHistoryDays;
  Invalidate;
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
  I, J, LBodyIndex, LCount, LSize, LStartIndex, LTargetIndex,
    LPointCount: Integer;
  LPoints: TArray<TPoint>;
  LCenter: TPoint;
  LColor: TColor;
  LScaleAU, LCutoffTime, LRatio: Double;
  LBoundaryPoint: TTrajectoryPoint;
  LScalePixels: Integer;
  LScaleLabel: string;
begin
  Canvas.Brush.Color := clBlack;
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
      LPoints[0] := WorldToScreen(
        LBoundaryPoint.XAU + LRatio *
          (FTrajectories[I].Points[LStartIndex].XAU - LBoundaryPoint.XAU),
        LBoundaryPoint.YAU + LRatio *
          (FTrajectories[I].Points[LStartIndex].YAU - LBoundaryPoint.YAU));
      LTargetIndex := 1;
    end;
    for J := LStartIndex to LCount - 1 do
    begin
      LPoints[LTargetIndex] := WorldToScreen(
        FTrajectories[I].Points[J].XAU,
        FTrajectories[I].Points[J].YAU);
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
    Canvas.Polyline(LPoints);
  end;

  for I := 0 to Length(FBodyInfo) - 1 do
  begin
    if not IsBodyVisible(I) then
      Continue;
    LCenter := WorldToScreen(FPositionX[I], FPositionY[I]);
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

  Canvas.Font.Color := RGB(150, 160, 175);
  Canvas.Font.Size := 8;
  Canvas.TextOut(12, 10, 'Left-drag: pan   Mouse wheel: zoom');
end;

procedure TSystemView.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited;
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
  WorldX, WorldY: Double;
begin
  inherited;
  if Button = mbLeft then
  begin
    FDragging := False;
    MouseCapture := False;
    Cursor := crCross;
    if not FDragMoved then
    begin
      LBestIndex := -1;
      LBestDistanceSquared := 12 * 12;
      for I := 0 to High(FBodyInfo) do
      begin
        LPoint := WorldToScreen(FPositionX[I], FPositionY[I]);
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
        WorldX := FCameraX + (X - ClientWidth * 0.5) / FZoom;
        WorldY := FCameraY - (Y - ClientHeight * 0.5) / FZoom;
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
