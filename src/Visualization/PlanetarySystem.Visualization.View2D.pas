unit PlanetarySystem.Visualization.View2D;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Controls,
  Vcl.Graphics,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types;

type
  TWorldPoint = record
    X: Double;
    Y: Double;
  end;

  TWorldTrail = TArray<TWorldPoint>;

  TSystemView = class(TCustomControl)
  private const
    TrailCapacity = 360;
    MaxTrailPoints = 250000;
    MaxTrailBodiesWithTrails = 2000;
  private
    FBodyInfo: TArray<TBodyInfo>;
    FPositionX: TArray<TDistanceAU>;
    FPositionY: TArray<TDistanceAU>;
    FTrails: TArray<TWorldTrail>;
    FTrailCounts: TArray<Integer>;
    FTrailNext: TArray<Integer>;
    FTrailCapacity: Integer;
    FCameraX: Double;
    FCameraY: Double;
    FZoom: Double;
    FDragging: Boolean;
    FLastMouse: TPoint;
    function WorldToScreen(const AX, AY: Double): TPoint;
    function BodyColor(const AKind: TBodyKind): TColor;
    function BodySize(const AKind: TBodyKind): Integer;
    procedure ResetTrails(const ACount: Integer);
    procedure AppendTrailPoint(const AIndex: Integer);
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
    procedure UpdateState(const AState: TSystemState);
    procedure ResetCamera;
  end;

implementation

uses
  System.Math,
  System.SysUtils,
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
  FCameraX := 0.0;
  FCameraY := 0.0;
  Cursor := crCross;
end;

procedure TSystemView.ResetCamera;
begin
  FCameraX := 0.0;
  FCameraY := 0.0;
  FZoom := 180.0;
  Invalidate;
end;

procedure TSystemView.ResetTrails(const ACount: Integer);
var
  I: Integer;
begin
  if ACount <= 0 then
    FTrailCapacity := 0
  else if (ACount > MaxTrailBodiesWithTrails) or
          (ACount > MaxTrailPoints div 12) then
    FTrailCapacity := 0
  else
    FTrailCapacity := Min(TrailCapacity, Max(12, MaxTrailPoints div ACount));

  if FTrailCapacity = 0 then
  begin
    SetLength(FTrails, 0);
    SetLength(FTrailCounts, 0);
    SetLength(FTrailNext, 0);
    Exit;
  end;

  SetLength(FTrails, ACount);
  SetLength(FTrailCounts, ACount);
  SetLength(FTrailNext, ACount);
  for I := 0 to ACount - 1 do
    SetLength(FTrails[I], FTrailCapacity);
end;

procedure TSystemView.AppendTrailPoint(const AIndex: Integer);
var
  LNext: Integer;
begin
  if (FTrailCapacity <= 0) or (AIndex < 0) or
     (AIndex >= Length(FTrails)) then
    Exit;

  LNext := FTrailNext[AIndex];
  FTrails[AIndex][LNext].X := FPositionX[AIndex];
  FTrails[AIndex][LNext].Y := FPositionY[AIndex];
  FTrailNext[AIndex] := (LNext + 1) mod FTrailCapacity;
  if FTrailCounts[AIndex] < FTrailCapacity then
    Inc(FTrailCounts[AIndex]);
end;

procedure TSystemView.UpdateState(const AState: TSystemState);
var
  I: Integer;
  LReset: Boolean;
begin
  if AState = nil then
    Exit;

  LReset := Length(FBodyInfo) <> AState.BodyCount;
  if not LReset then
    for I := 0 to AState.BodyCount - 1 do
      if FBodyInfo[I].Id <> AState.BodyInfo[I].Id then
      begin
        LReset := True;
        Break;
      end;

  if LReset then
    ResetTrails(AState.BodyCount);

  FBodyInfo := Copy(AState.BodyInfo, 0, Length(AState.BodyInfo));
  FPositionX := Copy(AState.PositionXAU, 0, Length(AState.PositionXAU));
  FPositionY := Copy(AState.PositionYAU, 0, Length(AState.PositionYAU));

  for I := 0 to AState.BodyCount - 1 do
    AppendTrailPoint(I);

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
  I, J, LIndex, LCount, LSize: Integer;
  LPoints: TArray<TPoint>;
  LCenter: TPoint;
  LColor: TColor;
  LScaleAU: Double;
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

  for I := 0 to Length(FTrails) - 1 do
  begin
    LCount := FTrailCounts[I];
    if LCount < 2 then
      Continue;

    SetLength(LPoints, LCount);
    for J := 0 to LCount - 1 do
    begin
      LIndex := (FTrailNext[I] - LCount + J + FTrailCapacity) mod FTrailCapacity;
      LPoints[J] := WorldToScreen(FTrails[I][LIndex].X, FTrails[I][LIndex].Y);
    end;

    Canvas.Pen.Color := BodyColor(FBodyInfo[I].Kind);
    Canvas.Pen.Width := 1;
    Canvas.Polyline(LPoints);
  end;

  for I := 0 to Length(FBodyInfo) - 1 do
  begin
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
  if Button = mbLeft then
  begin
    FDragging := True;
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
    FCameraX := FCameraX - (X - FLastMouse.X) / FZoom;
    FCameraY := FCameraY + (Y - FLastMouse.Y) / FZoom;
    FLastMouse := Point(X, Y);
    Invalidate;
  end;
end;

procedure TSystemView.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited;
  if Button = mbLeft then
  begin
    FDragging := False;
    MouseCapture := False;
    Cursor := crCross;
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
