unit MainForm;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.Graphics,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Visualization.View2D,
  PlanetarySystem.Physics.Diagnostics.System,
  PlanetarySystem.Physics.Orbits.Elements;

type
  TForm1 = class(TForm)
  private
    FEngine: TSimulationEngine;
    FView: TSystemView;
    FToolbar: TPanel;
    FStartButton: TButton;
    FPauseButton: TButton;
    FStopButton: TButton;
    FResetViewButton: TButton;
    FStatusLabel: TLabel;
    FDiagnosticsLabel: TLabel;
    FOrbitLabel: TLabel;
    FRefreshTimer: TTimer;
    FDisplayedTimeDays: Double;
    FInitialEnergy: Double;
    FInitialLinearMomentum: TVector3D;
    FInitialAngularMomentum: TVector3D;
    FHasInitialEnergy: Boolean;
    procedure StartButtonClick(Sender: TObject);
    procedure PauseButtonClick(Sender: TObject);
    procedure StopButtonClick(Sender: TObject);
    procedure ResetViewButtonClick(Sender: TObject);
    procedure RefreshTimerTick(Sender: TObject);
    procedure UpdateStatus;
    procedure UpdateDiagnostics(const AState: TSystemState;
      const ASetReference: Boolean = False);
    procedure UpdateOrbitalElements(const AState: TSystemState);
    function CreateInitialSystem: TSystemState;
  published
    procedure FormCreate(Sender: TObject);
  public
    destructor Destroy; override;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

uses
  System.Math;

function VectorLength(const AVector: TVector3D): Double;
begin
  Result := Sqrt(Sqr(AVector.X) + Sqr(AVector.Y) + Sqr(AVector.Z));
end;

destructor TForm1.Destroy;
begin
  if Assigned(FRefreshTimer) then
    FRefreshTimer.Enabled := False;
  if Assigned(FEngine) then
  begin
    FEngine.Stop;
    FEngine.Free;
    FEngine := nil;
  end;
  inherited;
end;

function TForm1.CreateInitialSystem: TSystemState;
var
  InnerMass, OuterMass, TotalMass: Double;
  InnerVelocity, OuterVelocity: Double;
  CenterX, CenterVelocityY: Double;
begin
  Result := TSystemState.Create;
  try
    Result.SetBodyCount(3);

    InnerMass := 0.001;
    OuterMass := 0.0005;
    TotalMass := 1.0 + InnerMass + OuterMass;

    InnerVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + InnerMass));
    OuterVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + OuterMass) / 1.6);

    // Start with two approximately circular, prograde orbits. Shift the
    // complete configuration to its barycentric position and velocity.
    CenterX := (InnerMass - 1.6 * OuterMass) / TotalMass;
    CenterVelocityY := (InnerMass * InnerVelocity -
      OuterMass * OuterVelocity) / TotalMass;

    Result.BodyInfo[0].Id := 1;
    Result.BodyInfo[0].Name := 'Star';
    Result.BodyInfo[0].Kind := bkStar;
    Result.MassSolar[0] := 1.0;
    Result.RadiusAU[0] := 0.00465047;
    Result.PositionXAU[0] := -CenterX;
    Result.VelocityYAUPerDay[0] := -CenterVelocityY;

    Result.BodyInfo[1].Id := 2;
    Result.BodyInfo[1].Name := 'Inner planet';
    Result.BodyInfo[1].Kind := bkPlanet;
    Result.MassSolar[1] := InnerMass;
    Result.RadiusAU[1] := 4.0E-5;
    Result.PositionXAU[1] := 1.0 - CenterX;
    Result.VelocityYAUPerDay[1] := InnerVelocity - CenterVelocityY;

    Result.BodyInfo[2].Id := 3;
    Result.BodyInfo[2].Name := 'Outer planet';
    Result.BodyInfo[2].Kind := bkPlanet;
    Result.MassSolar[2] := OuterMass;
    Result.RadiusAU[2] := 3.0E-5;
    Result.PositionXAU[2] := -1.6 - CenterX;
    Result.VelocityYAUPerDay[2] := -OuterVelocity - CenterVelocityY;
  except
    Result.Free;
    raise;
  end;
end;
procedure TForm1.FormCreate(Sender: TObject);
var
  InitialState: TSystemState;
begin
  Caption := 'Planetary System Simulator';
  Width := 1100;
  Height := 720;
  Position := poScreenCenter;

  FToolbar := TPanel.Create(Self);
  FToolbar.Parent := Self;
  FToolbar.Align := alTop;
  FToolbar.Height := 124;
  FToolbar.BevelOuter := bvNone;
  FToolbar.ParentBackground := False;
  FToolbar.Color := clBtnFace;

  FStartButton := TButton.Create(Self);
  FStartButton.Parent := FToolbar;
  FStartButton.SetBounds(8, 8, 84, 30);
  FStartButton.Caption := 'Start';
  FStartButton.OnClick := StartButtonClick;

  FPauseButton := TButton.Create(Self);
  FPauseButton.Parent := FToolbar;
  FPauseButton.SetBounds(100, 8, 84, 30);
  FPauseButton.Caption := 'Pause';
  FPauseButton.Enabled := False;
  FPauseButton.OnClick := PauseButtonClick;

  FStopButton := TButton.Create(Self);
  FStopButton.Parent := FToolbar;
  FStopButton.SetBounds(192, 8, 84, 30);
  FStopButton.Caption := 'Stop';
  FStopButton.Enabled := False;
  FStopButton.OnClick := StopButtonClick;

  FResetViewButton := TButton.Create(Self);
  FResetViewButton.Parent := FToolbar;
  FResetViewButton.SetBounds(284, 8, 104, 30);
  FResetViewButton.Caption := 'Reset view';
  FResetViewButton.OnClick := ResetViewButtonClick;

  FStatusLabel := TLabel.Create(Self);
  FStatusLabel.Parent := FToolbar;
  FStatusLabel.AutoSize := False;
  FStatusLabel.SetBounds(400, 8, 680, 30);
  FStatusLabel.Anchors := [akTop, akRight];
  FStatusLabel.Layout := tlCenter;
  FStatusLabel.Alignment := taRightJustify;
  FStatusLabel.Margins.Right := 12;
  FStatusLabel.Caption := 'Ready';

  FDiagnosticsLabel := TLabel.Create(Self);
  FDiagnosticsLabel.Parent := FToolbar;
  FDiagnosticsLabel.AutoSize := False;
  FDiagnosticsLabel.SetBounds(8, 48, 1070, 20);
  FDiagnosticsLabel.Anchors := [akLeft, akTop, akRight];
  FDiagnosticsLabel.Caption := 'Diagnostics unavailable';

  FOrbitLabel := TLabel.Create(Self);
  FOrbitLabel.Parent := FToolbar;
  FOrbitLabel.AutoSize := False;
  FOrbitLabel.SetBounds(8, 70, 1070, 48);
  FOrbitLabel.Anchors := [akLeft, akTop, akRight];
  FOrbitLabel.Font.Size := 8;
  FOrbitLabel.WordWrap := True;
  FOrbitLabel.Caption := 'Orbital elements unavailable';

  FView := TSystemView.Create(Self);
  FView.Parent := Self;
  FView.Align := alClient;

  InitialState := CreateInitialSystem;
  try
    FEngine := TSimulationEngine.Create(InitialState);
    FView.UpdateState(InitialState);
    FDisplayedTimeDays := InitialState.TimeDays;
    UpdateDiagnostics(InitialState, True);
    UpdateOrbitalElements(InitialState);
  finally
    InitialState.Free;
  end;

  FRefreshTimer := TTimer.Create(Self);
  FRefreshTimer.Enabled := False;
  FRefreshTimer.Interval := 33;
  FRefreshTimer.OnTimer := RefreshTimerTick;
  UpdateStatus;
end;

procedure TForm1.StartButtonClick(Sender: TObject);
begin
  if not Assigned(FEngine) or (FEngine.Status <> ssIdle) then
    Exit;

  try
    FEngine.TargetStepsPerSecond := 60.0;
    FEngine.Start(365.25 * 1000.0, 1.0);

    FStartButton.Enabled := False;
    FPauseButton.Enabled := True;
    FStopButton.Enabled := True;
    FRefreshTimer.Enabled := True;
    UpdateStatus;
  except
    on E: Exception do
    begin
      FStatusLabel.Caption := 'Start failed: ' + E.Message;
      FStartButton.Enabled := True;
    end;
  end;
end;

procedure TForm1.PauseButtonClick(Sender: TObject);
begin
  if not Assigned(FEngine) then
    Exit;

  case FEngine.Status of
    ssRunning:
      begin
        FEngine.Pause;
        FPauseButton.Caption := 'Resume';
      end;
    ssPaused:
      begin
        FEngine.Resume;
        FPauseButton.Caption := 'Pause';
      end;
  end;
  UpdateStatus;
end;

procedure TForm1.StopButtonClick(Sender: TObject);
begin
  if Assigned(FEngine) then
    FEngine.Stop;
  RefreshTimerTick(nil);
end;

procedure TForm1.ResetViewButtonClick(Sender: TObject);
begin
  FView.ResetCamera;
end;

procedure TForm1.UpdateDiagnostics(const AState: TSystemState;
  const ASetReference: Boolean);
var
  Values: TSystemDiagnosticsData;
  EnergyErrorPercent, MomentumDrift, AngularMomentumDrift: Double;
  MomentumDifference, AngularMomentumDifference: TVector3D;
  EnergyText: string;
begin
  Values := TSystemDiagnostics.Calculate(AState);

  if ASetReference then
  begin
    FInitialEnergy := Values.TotalEnergy;
    FInitialLinearMomentum := Values.LinearMomentum;
    FInitialAngularMomentum := Values.AngularMomentum;
    FHasInitialEnergy := Abs(FInitialEnergy) > 1.0E-30;
  end;

  if FHasInitialEnergy then
  begin
    EnergyErrorPercent :=
      100.0 * (Values.TotalEnergy - FInitialEnergy) / Abs(FInitialEnergy);
    EnergyText := Format('dE/E0: %+.6g%%', [EnergyErrorPercent]);
  end
  else
    EnergyText := 'dE/E0: n/a';

  MomentumDifference.X := Values.LinearMomentum.X - FInitialLinearMomentum.X;
  MomentumDifference.Y := Values.LinearMomentum.Y - FInitialLinearMomentum.Y;
  MomentumDifference.Z := Values.LinearMomentum.Z - FInitialLinearMomentum.Z;
  AngularMomentumDifference.X := Values.AngularMomentum.X - FInitialAngularMomentum.X;
  AngularMomentumDifference.Y := Values.AngularMomentum.Y - FInitialAngularMomentum.Y;
  AngularMomentumDifference.Z := Values.AngularMomentum.Z - FInitialAngularMomentum.Z;
  MomentumDrift := VectorLength(MomentumDifference);
  AngularMomentumDrift := VectorLength(AngularMomentumDifference);

  FDiagnosticsLabel.Caption := Format(
    '%s  |  dP: %.6g  solar-mass AU/day  |  dL: %.6g  solar-mass AU^2/day',
    [EnergyText, MomentumDrift, AngularMomentumDrift]);
end;

procedure TForm1.UpdateOrbitalElements(const AState: TSystemState);
var
  CentralIndex, I: Integer;
  Elements: TOrbitalElements;
  RegimeText, SemiMajorText, PeriodText, ApoapsisText: string;
  CentralName, OrbitingName, LineText: string;
begin
  if AState.BodyCount < 2 then
  begin
    FOrbitLabel.Caption :=
      'Orbital elements unavailable: at least two bodies are required';
    Exit;
  end;

  CentralIndex := 0;
  for I := 1 to AState.BodyCount - 1 do
    if AState.MassSolar[I] > AState.MassSolar[CentralIndex] then
      CentralIndex := I;

  CentralName := AState.BodyInfo[CentralIndex].Name;
  if CentralName = '' then
    CentralName := Format('Body %d', [CentralIndex]);

  FOrbitLabel.Caption := '';
  for I := 0 to AState.BodyCount - 1 do
  begin
    if I = CentralIndex then
      Continue;

    OrbitingName := AState.BodyInfo[I].Name;
    if OrbitingName = '' then
      OrbitingName := Format('Body %d', [I]);

    try
      Elements := TOrbitalElementsCalculator.Calculate(
        AState, CentralIndex, I);

      case Elements.Regime of
        ortElliptic: RegimeText := 'Elliptic';
        ortParabolic: RegimeText := 'Parabolic';
        ortHyperbolic: RegimeText := 'Hyperbolic';
      else
        RegimeText := 'Unknown';
      end;

      if Elements.HasSemiMajorAxis then
        SemiMajorText := FormatFloat('0.000000', Elements.SemiMajorAxisAU)
      else
        SemiMajorText := 'n/a';

      if Elements.HasPeriod then
        PeriodText := FormatFloat('0.00', Elements.PeriodDays)
      else
        PeriodText := 'n/a';

      if Elements.HasApoapsis then
        ApoapsisText := FormatFloat('0.000000', Elements.ApoapsisDistanceAU)
      else
        ApoapsisText := 'n/a';

      LineText := Format(
        '%s/%s %s | a=%s AU e=%.5f i=%.2f deg | q=%.5f Q=%s AU | T=%s d',
        [OrbitingName, CentralName, RegimeText, SemiMajorText,
         Elements.Eccentricity, Elements.InclinationRad * 180.0 / Pi,
         Elements.PeriapsisDistanceAU, ApoapsisText, PeriodText]);
    except
      on E: Exception do
        LineText := OrbitingName + ': orbital elements unavailable: ' +
          E.Message;
    end;

    if FOrbitLabel.Caption <> '' then
      FOrbitLabel.Caption := FOrbitLabel.Caption + sLineBreak;
    FOrbitLabel.Caption := FOrbitLabel.Caption + LineText;
  end;
end;
procedure TForm1.RefreshTimerTick(Sender: TObject);
var
  Snapshot: TSystemState;
  LStatus: TSimulationStatus;
begin
  if not Assigned(FEngine) then
    Exit;

  Snapshot := FEngine.GetSnapshot;
  try
    FView.UpdateState(Snapshot);
    FDisplayedTimeDays := Snapshot.TimeDays;
    UpdateDiagnostics(Snapshot);
    UpdateOrbitalElements(Snapshot);
  finally
    Snapshot.Free;
  end;

  LStatus := FEngine.Status;
  UpdateStatus;

  if LStatus in [ssCompleted, ssStopped, ssFailed] then
  begin
    FRefreshTimer.Enabled := False;
    FPauseButton.Enabled := False;
    FStopButton.Enabled := False;
    FPauseButton.Caption := 'Pause';
    if LStatus = ssFailed then
      FStatusLabel.Caption := FStatusLabel.Caption + ' | ' + FEngine.ErrorMessage;
  end;
end;

procedure TForm1.UpdateStatus;
var
  StatusText: string;
begin
  if not Assigned(FEngine) then
    Exit;

  case FEngine.Status of
    ssIdle: StatusText := 'Ready';
    ssRunning: StatusText := 'Running';
    ssPaused: StatusText := 'Paused';
    ssCompleted: StatusText := 'Completed';
    ssStopped: StatusText := 'Stopped';
    ssFailed: StatusText := 'Failed';
  else
    StatusText := 'Unknown';
  end;

  FStatusLabel.Caption := Format(
    '%s  |  Time: %.2f days  |  Steps: %s  |  60 steps/s',
    [StatusText, FDisplayedTimeDays,
     FormatFloat('0', FEngine.CompletedSteps)]);
end;

end.
