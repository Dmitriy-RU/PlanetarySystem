unit MainForm;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Graphics,
  Vcl.Dialogs,
  PlanetarySystem.UI.WindowPlacement,
  PlanetarySystem.UI.TrajectorySettings,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Simulation.Checkpoint,
  PlanetarySystem.Simulation.Persistence,
  PlanetarySystem.Simulation.Trajectories,
  PlanetarySystem.Visualization.View2D,
  PlanetarySystem.Physics.Diagnostics.System,
  PlanetarySystem.Physics.Orbits.Elements,
  PlanetarySystem.Physics.Events.Encounters;

type
  TForm1 = class(TForm)
  private
    FEngine: TSimulationEngine;
    FMainPlacementRestored: Boolean;
    FView: TSystemView;
    FDiagnosticsWindow: TForm;
    FEventsWindow: TForm;
    FShowDiagnosticsButton: TButton;
    FShowEventsButton: TButton;
    FSaveButton: TButton;
    FLoadButton: TButton;
    FSettingsButton: TButton;
    FRunEndTimeDays: Double;
    FRunTimeStepDays: Double;
    FToolbar: TPanel;
    FStartButton: TButton;
    FPauseButton: TButton;
    FStopButton: TButton;
    FResetViewButton: TButton;
    FStatusLabel: TLabel;
    FSpeedLabel: TLabel;
    FSpeedTrackBar: TTrackBar;
    FDiagnosticsLabel: TLabel;
    FOrbitLabel: TLabel;
    FEventPanel: TPanel;
    FEventHeader: TPanel;
    FEventOptionsPanel: TPanel;
    FPauseOnEncounterCheckBox: TCheckBox;
    FPauseOnEscapeCheckBox: TCheckBox;
    FEventList: TListView;
    FEventDetails: TMemo;
    FEventFilter: TComboBox;
    FEventBodyFilter: TEdit;
    FEventCountLabel: TLabel;
    FEventsDirty: Boolean;
    FLastEventSequence: UInt64;
    FRefreshTimer: TTimer;
    FDisplayedTimeDays: Double;
    FTargetSimulationDaysPerSecond: Double;
  FActualSimulationDaysPerSecond: Double;
  FLastSpeedSampleTimeDays: Double;
  FLastSpeedSampleTicks: Int64;
    FInitialEnergy: Double;
    FInitialLinearMomentum: TVector3D;
    FInitialAngularMomentum: TVector3D;
    FHasInitialEnergy: Boolean;
    FAdaptivePlaybackRate: Double;
    FLastAdaptiveUpdateTicks: Int64;
    FLastEncounterTicks: Int64;
    FLastEncounterCheckTicks: Int64;
    FLastEncounterTargetRate: Double;
    procedure StartButtonClick(Sender: TObject);
    procedure PauseButtonClick(Sender: TObject);
    procedure StopButtonClick(Sender: TObject);
    procedure ResetViewButtonClick(Sender: TObject);
    procedure ShowDiagnosticsWindowClick(Sender: TObject);
    procedure ShowEventsWindowClick(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure LoadButtonClick(Sender: TObject);
    procedure SettingsButtonClick(Sender: TObject);
    procedure AuxiliaryWindowClose(Sender: TObject; var Action: TCloseAction);
    procedure SpeedTrackBarChange(Sender: TObject);
    procedure UpdateSpeedLabel;
    procedure UpdateAdaptivePlaybackRate(const AState: TSystemState);
    procedure RefreshTimerTick(Sender: TObject);
    procedure EventFilterChange(Sender: TObject);
    procedure EventPauseOptionsChange(Sender: TObject);
    procedure EventListSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure RefreshEventJournal;
    procedure UpdateEventDetails;
    procedure UpdateStatus;
    procedure UpdateDiagnostics(const AState: TSystemState;
      const ASetReference: Boolean = False);
    procedure UpdateOrbitalElements(const AState: TSystemState);
    function CreateInitialSystem: TSystemState;
  published
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  public
    destructor Destroy; override;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

uses
  System.Math,
  System.Diagnostics;

function VectorLength(const AVector: TVector3D): Double;
begin
  Result := Sqrt(Sqr(AVector.X) + Sqr(AVector.Y) + Sqr(AVector.Z));
end;

procedure SetKeplerianBodyState(const AState: TSystemState;
  const ABodyIndex: Integer; const AMassSolar, ASemiMajorAxisAU,
  AEccentricity, AArgumentPeriapsisRad, ATrueAnomalyRad: Double);
var
  P, Radius, Mu, VelocityScale: Double;
  XPerifocal, YPerifocal, VXPerifocal, VYPerifocal: Double;
  CosOmega, SinOmega: Double;
begin
  P := ASemiMajorAxisAU * (1.0 - Sqr(AEccentricity));
  Radius := P / (1.0 + AEccentricity * Cos(ATrueAnomalyRad));
  Mu := GravitationalConstantAU3PerSolarMassDay2 *
    (1.0 + AMassSolar);
  VelocityScale := Sqrt(Mu / P);

  XPerifocal := Radius * Cos(ATrueAnomalyRad);
  YPerifocal := Radius * Sin(ATrueAnomalyRad);
  VXPerifocal := -VelocityScale * Sin(ATrueAnomalyRad);
  VYPerifocal := VelocityScale *
    (AEccentricity + Cos(ATrueAnomalyRad));

  CosOmega := Cos(AArgumentPeriapsisRad);
  SinOmega := Sin(AArgumentPeriapsisRad);

  AState.PositionXAU[ABodyIndex] :=
    XPerifocal * CosOmega - YPerifocal * SinOmega;
  AState.PositionYAU[ABodyIndex] :=
    XPerifocal * SinOmega + YPerifocal * CosOmega;
  AState.VelocityXAUPerDay[ABodyIndex] :=
    VXPerifocal * CosOmega - VYPerifocal * SinOmega;
  AState.VelocityYAUPerDay[ABodyIndex] :=
    VXPerifocal * SinOmega + VYPerifocal * CosOmega;
end;

destructor TForm1.Destroy;
begin
  SaveWindowPlacement(Self, 'Main');
  if Assigned(FDiagnosticsWindow) then
    SaveWindowPlacement(FDiagnosticsWindow, 'Diagnostics');
  if Assigned(FEventsWindow) then
    SaveWindowPlacement(FEventsWindow, 'Events');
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
  InnerMass, OuterMass, AsteroidMass, TotalMass: Double;
  InnerVelocity, OuterVelocity: Double;
  CenterX, CenterY, CenterVelocityX, CenterVelocityY: Double;
  I: Integer;
begin
  Result := TSystemState.Create;
  try
    Result.SetBodyCount(5);

    InnerMass := 0.001;
    OuterMass := 0.0005;
    AsteroidMass := 1.0E-10;

    InnerVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + InnerMass));
    OuterVelocity := Sqrt(
      GravitationalConstantAU3PerSolarMassDay2 * (1.0 + OuterMass) / 1.6);

    Result.BodyInfo[0].Id := 1;
    Result.BodyInfo[0].Name := 'Star';
    Result.BodyInfo[0].Kind := bkStar;
    Result.MassSolar[0] := 1.0;
    Result.RadiusAU[0] := 0.00465047;

    Result.BodyInfo[1].Id := 2;
    Result.BodyInfo[1].Name := 'Inner planet';
    Result.BodyInfo[1].Kind := bkPlanet;
    Result.MassSolar[1] := InnerMass;
    Result.RadiusAU[1] := 4.0E-5;
    Result.PositionXAU[1] := 1.0;
    Result.VelocityYAUPerDay[1] := InnerVelocity;

    Result.BodyInfo[2].Id := 3;
    Result.BodyInfo[2].Name := 'Outer planet';
    Result.BodyInfo[2].Kind := bkPlanet;
    Result.MassSolar[2] := OuterMass;
    Result.RadiusAU[2] := 3.0E-5;
    Result.PositionXAU[2] := -1.6;
    Result.VelocityYAUPerDay[2] := -OuterVelocity;

    // Both eccentric asteroid orbits cross the nominal orbital radii of
    // both planets (1.0 AU and 1.6 AU). Their different apsidal directions
    // and phases produce distinct trajectories in the 2D demonstration.
    Result.BodyInfo[3].Id := 4;
    Result.BodyInfo[3].Name := 'Crossing asteroid A';
    Result.BodyInfo[3].Kind := bkAsteroid;
    Result.MassSolar[3] := AsteroidMass;
    Result.RadiusAU[3] := 2.0E-6;
    SetKeplerianBodyState(Result, 3, AsteroidMass,
      1.3, 0.5, 0.0, Pi / 3.0);

    Result.BodyInfo[4].Id := 5;
    Result.BodyInfo[4].Name := 'Crossing asteroid B';
    Result.BodyInfo[4].Kind := bkAsteroid;
    Result.MassSolar[4] := AsteroidMass;
    Result.RadiusAU[4] := 2.0E-6;
    SetKeplerianBodyState(Result, 4, AsteroidMass,
      1.3, 0.5, Pi / 3.0, 4.0 * Pi / 3.0);

    // Shift all five bodies to the barycentric frame.
    TotalMass := 0.0;
    CenterX := 0.0;
    CenterY := 0.0;
    CenterVelocityX := 0.0;
    CenterVelocityY := 0.0;
    for I := 0 to Result.BodyCount - 1 do
    begin
      TotalMass := TotalMass + Result.MassSolar[I];
      CenterX := CenterX + Result.MassSolar[I] * Result.PositionXAU[I];
      CenterY := CenterY + Result.MassSolar[I] * Result.PositionYAU[I];
      CenterVelocityX := CenterVelocityX +
        Result.MassSolar[I] * Result.VelocityXAUPerDay[I];
      CenterVelocityY := CenterVelocityY +
        Result.MassSolar[I] * Result.VelocityYAUPerDay[I];
    end;
    CenterX := CenterX / TotalMass;
    CenterY := CenterY / TotalMass;
    CenterVelocityX := CenterVelocityX / TotalMass;
    CenterVelocityY := CenterVelocityY / TotalMass;

    for I := 0 to Result.BodyCount - 1 do
    begin
      Result.PositionXAU[I] := Result.PositionXAU[I] - CenterX;
      Result.PositionYAU[I] := Result.PositionYAU[I] - CenterY;
      Result.VelocityXAUPerDay[I] :=
        Result.VelocityXAUPerDay[I] - CenterVelocityX;
      Result.VelocityYAUPerDay[I] :=
        Result.VelocityYAUPerDay[I] - CenterVelocityY;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  InitialState: TSystemState;
  TrajectoryHistoryDays, TrajectoryDistanceAU: Double;
begin
  Caption := 'Planetary System Simulator';
  Position := poDesigned;

  FDiagnosticsWindow := TForm.Create(Self);
  FDiagnosticsWindow.Caption := 'System diagnostics and orbital elements';
  FDiagnosticsWindow.Position := poDesigned;
  FDiagnosticsWindow.BorderStyle := bsSizeable;
  FDiagnosticsWindow.Width := 900;
  FDiagnosticsWindow.Height := 320;
  FDiagnosticsWindow.OnClose := AuxiliaryWindowClose;
  RestoreWindowPlacement(FDiagnosticsWindow, 'Diagnostics', 900, 320);

  FEventsWindow := TForm.Create(Self);
  FEventsWindow.Caption := 'Simulation event journal';
  FEventsWindow.Position := poDesigned;
  FEventsWindow.BorderStyle := bsSizeable;
  FEventsWindow.Width := 1100;
  FEventsWindow.Height := 430;
  FEventsWindow.OnClose := AuxiliaryWindowClose;
  RestoreWindowPlacement(FEventsWindow, 'Events', 1100, 430);

  FToolbar := TPanel.Create(Self);
  FToolbar.Parent := Self;
  FToolbar.Align := alTop;
  FToolbar.Height := 90;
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
  FStatusLabel.SetBounds(862, 8, 300, 30);
  FStatusLabel.Anchors := [akTop, akRight];
  FStatusLabel.Layout := tlCenter;
  FStatusLabel.Alignment := taRightJustify;
  FStatusLabel.Margins.Right := 12;
  FStatusLabel.Caption := 'Ready';

  FSaveButton := TButton.Create(Self);
  FSaveButton.Parent := FToolbar;
  FSaveButton.SetBounds(610, 8, 72, 30);
  FSaveButton.Caption := 'Save';
  FSaveButton.OnClick := SaveButtonClick;

  FLoadButton := TButton.Create(Self);
  FLoadButton.Parent := FToolbar;
  FLoadButton.SetBounds(690, 8, 72, 30);
  FLoadButton.Caption := 'Load';
  FLoadButton.OnClick := LoadButtonClick;

  FSettingsButton := TButton.Create(Self);
  FSettingsButton.Parent := FToolbar;
  FSettingsButton.SetBounds(770, 8, 84, 30);
  FSettingsButton.Caption := 'Settings';
  FSettingsButton.OnClick := SettingsButtonClick;

  FShowDiagnosticsButton := TButton.Create(Self);
  FShowDiagnosticsButton.Parent := FToolbar;
  FShowDiagnosticsButton.SetBounds(400, 8, 100, 30);
  FShowDiagnosticsButton.Caption := 'Diagnostics';
  FShowDiagnosticsButton.OnClick := ShowDiagnosticsWindowClick;

  FShowEventsButton := TButton.Create(Self);
  FShowEventsButton.Parent := FToolbar;
  FShowEventsButton.SetBounds(510, 8, 90, 30);
  FShowEventsButton.Caption := 'Events';
  FShowEventsButton.OnClick := ShowEventsWindowClick;

  FSpeedLabel := TLabel.Create(Self);
  FSpeedLabel.Parent := FToolbar;
  FSpeedLabel.SetBounds(8, 48, 240, 24);
  FSpeedLabel.Layout := tlCenter;
  FSpeedLabel.Caption := 'Simulation speed';

  FSpeedTrackBar := TTrackBar.Create(Self);
  FSpeedTrackBar.Parent := FToolbar;
  FSpeedTrackBar.SetBounds(252, 42, 360, 34);
  FSpeedTrackBar.Min := 0;
  FSpeedTrackBar.Max := 500;
  FSpeedTrackBar.Frequency := 50;
  FSpeedTrackBar.Position := 60;
  FSpeedTrackBar.ShowHint := True;
  FSpeedTrackBar.Hint := 'Simulated days per real second';
  FSpeedTrackBar.OnChange := SpeedTrackBarChange;
  FTargetSimulationDaysPerSecond := FSpeedTrackBar.Position;

  FDiagnosticsLabel := TLabel.Create(Self);
  FDiagnosticsLabel.Parent := FDiagnosticsWindow;
  FDiagnosticsLabel.AutoSize := False;
  FDiagnosticsLabel.SetBounds(8, 8, 860, 24);
  FDiagnosticsLabel.Anchors := [akLeft, akTop, akRight];
  FDiagnosticsLabel.Caption := 'Diagnostics unavailable';

  FOrbitLabel := TLabel.Create(Self);
  FOrbitLabel.Parent := FDiagnosticsWindow;
  FOrbitLabel.AutoSize := False;
//  FOrbitLabel.SetBounds(8, 70, 1070, 48);
  FOrbitLabel.SetBounds(8, 40, 860, 240);
  FOrbitLabel.Anchors := [akLeft, akTop, akRight, akBottom];
  FOrbitLabel.Font.Size := 9;
  FOrbitLabel.WordWrap := True;
  FOrbitLabel.Caption := 'Orbital elements unavailable';


  FEventPanel := TPanel.Create(Self);
  FEventPanel.Parent := FEventsWindow;
  FEventPanel.Align := alClient;
  FEventPanel.Height := 430;
  FEventPanel.BevelOuter := bvNone;
  FEventPanel.ParentBackground := False;
  FEventPanel.Color := clBtnFace;

  FEventHeader := TPanel.Create(Self);
  FEventHeader.Parent := FEventPanel;
  FEventHeader.Align := alTop;
  FEventHeader.Height := 34;
  FEventHeader.BevelOuter := bvNone;

  FEventOptionsPanel := TPanel.Create(Self);
  FEventOptionsPanel.Parent := FEventPanel;
  FEventOptionsPanel.Align := alTop;
  FEventOptionsPanel.Height := 30;
  FEventOptionsPanel.BevelOuter := bvNone;

  FPauseOnEncounterCheckBox := TCheckBox.Create(Self);
  FPauseOnEncounterCheckBox.Parent := FEventOptionsPanel;
  FPauseOnEncounterCheckBox.SetBounds(8, 4, 250, 22);
  FPauseOnEncounterCheckBox.Caption := 'Pause on gravitational encounter';
  FPauseOnEncounterCheckBox.OnClick := EventPauseOptionsChange;

  FPauseOnEscapeCheckBox := TCheckBox.Create(Self);
  FPauseOnEscapeCheckBox.Parent := FEventOptionsPanel;
  FPauseOnEscapeCheckBox.SetBounds(270, 4, 220, 22);
  FPauseOnEscapeCheckBox.Caption := 'Pause on escape candidate';
  FPauseOnEscapeCheckBox.OnClick := EventPauseOptionsChange;

  FEventCountLabel := TLabel.Create(Self);
  FEventCountLabel.Parent := FEventHeader;
  FEventCountLabel.Align := alLeft;
  FEventCountLabel.Width := 125;
  FEventCountLabel.Layout := tlCenter;
  FEventCountLabel.Caption := 'Events: 0';

  FEventFilter := TComboBox.Create(Self);
  FEventFilter.Parent := FEventHeader;
  FEventFilter.Align := alLeft;
  FEventFilter.Width := 170;
  FEventFilter.Style := csDropDownList;
  FEventFilter.Items.Add('All event types');
  FEventFilter.Items.Add('Gravitational encounters');
  FEventFilter.Items.Add('Escape candidates');
  FEventFilter.ItemIndex := 0;
  FEventFilter.OnChange := EventFilterChange;

  FEventBodyFilter := TEdit.Create(Self);
  FEventBodyFilter.Parent := FEventHeader;
  FEventBodyFilter.Align := alClient;
  FEventBodyFilter.TextHint := 'Filter by body name';
  FEventBodyFilter.OnChange := EventFilterChange;

  FEventDetails := TMemo.Create(Self);
  FEventDetails.Parent := FEventPanel;
  FEventDetails.Align := alRight;
  FEventDetails.Width := 330;
  FEventDetails.ReadOnly := True;
  FEventDetails.ScrollBars := ssVertical;
  FEventDetails.WordWrap := False;
  FEventDetails.Lines.Text := 'Select an event to inspect its details';

  FEventList := TListView.Create(Self);
  FEventList.Parent := FEventPanel;
  FEventList.Align := alClient;
  FEventList.ViewStyle := vsReport;
  FEventList.ReadOnly := True;
  FEventList.RowSelect := True;
  FEventList.HideSelection := False;
  FEventList.Columns.Add.Caption := 'Time (days)';
  FEventList.Columns[0].Width := 100;
  FEventList.Columns.Add.Caption := 'Event';
  FEventList.Columns[1].Width := 155;
  FEventList.Columns.Add.Caption := 'Bodies';
  FEventList.Columns[2].Width := 250;
  FEventList.Columns.Add.Caption := 'Distance (AU)';
  FEventList.Columns[3].Width := 110;
  FEventList.Columns.Add.Caption := 'Speed (AU/day)';
  FEventList.Columns[4].Width := 110;
  FEventList.Columns.Add.Caption := 'Sequence';
  FEventList.Columns[5].Width := 0;
  FEventList.OnSelectItem := EventListSelectItem;
  FEventsDirty := True;

  FView := TSystemView.Create(Self);
  FView.Parent := Self;
  FView.Align := alClient;

  FRunEndTimeDays := 365.25 * 100000.0;
  FRunTimeStepDays := 0.01;
  LoadTrajectorySettings(TrajectoryHistoryDays, TrajectoryDistanceAU);
  InitialState := CreateInitialSystem;
  try
    FEngine := TSimulationEngine.Create(InitialState);
    FEngine.TrajectoryHistoryDays := TrajectoryHistoryDays;
    FEngine.TrajectoryDistanceAU := TrajectoryDistanceAU;
    FEngine.PauseOnGravitationalEncounter :=
      FPauseOnEncounterCheckBox.Checked;
    FEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
    FView.UpdateState(InitialState, FEngine.GetTrajectoriesSnapshot);
    FDisplayedTimeDays := InitialState.TimeDays;
    FLastSpeedSampleTimeDays := InitialState.TimeDays;
    FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
    UpdateDiagnostics(InitialState, True);
    UpdateOrbitalElements(InitialState);
  finally
    InitialState.Free;
  end;

  FRefreshTimer := TTimer.Create(Self);
  FRefreshTimer.Enabled := False;
  FRefreshTimer.Interval := 33;
  FRefreshTimer.OnTimer := RefreshTimerTick;
  RefreshEventJournal;
  UpdateSpeedLabel;
  UpdateStatus;
  FDiagnosticsWindow.Show;
  FEventsWindow.Show;
end;

procedure TForm1.FormShow(Sender: TObject);
begin
  if FMainPlacementRestored then
    Exit;

  FMainPlacementRestored := True;
  RestoreWindowPlacement(Self, 'Main', 1100, 720);
end;

procedure TForm1.StartButtonClick(Sender: TObject);
begin
  if not Assigned(FEngine) or (FEngine.Status <> ssIdle) then
    Exit;

  try
    FEngine.TargetSimulationDaysPerSecond := FTargetSimulationDaysPerSecond;
    if FTargetSimulationDaysPerSecond <= 0.0 then
      FAdaptivePlaybackRate := 500.0
    else
      FAdaptivePlaybackRate := FTargetSimulationDaysPerSecond;
    FLastAdaptiveUpdateTicks := TStopwatch.GetTimeStamp;
    FLastEncounterTicks := 0;
    FLastEncounterCheckTicks := 0;
    FLastEncounterTargetRate := FAdaptivePlaybackRate;
    FActualSimulationDaysPerSecond := 0.0;
    FLastSpeedSampleTimeDays := FDisplayedTimeDays;
    FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
    UpdateSpeedLabel;
    FEngine.Start(FRunEndTimeDays, FRunTimeStepDays);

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

procedure TForm1.SaveButtonClick(Sender: TObject);
var
  Dialog: TSaveDialog;
  Checkpoint: TSimulationCheckpoint;
begin
  Dialog := TSaveDialog.Create(Self);
  try
    Dialog.Title := 'Save simulation checkpoint';
    Dialog.Filter := 'Simulation checkpoint (*.psim.json)|*.psim.json|JSON files (*.json)|*.json';
    Dialog.DefaultExt := 'psim.json';
    Dialog.FileName := 'simulation.psim.json';
    if not Dialog.Execute then
    begin
      Dialog.Free;
      Exit;
    end;

    Checkpoint := FEngine.CreateCheckpoint;
    try
      SaveCheckpointToFile(Checkpoint, Dialog.FileName);
    finally
      Checkpoint.Free;
    end;
    FStatusLabel.Caption := 'Checkpoint saved';
  except
    on E: Exception do
      FStatusLabel.Caption := 'Save failed: ' + E.Message;
  end;
  Dialog.Free;
end;

procedure TForm1.LoadButtonClick(Sender: TObject);
var
  Dialog: TOpenDialog;
  Checkpoint: TSimulationCheckpoint;
  NewEngine: TSimulationEngine;
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
  SavedRate: Double;
begin
  if FEngine.Status in [ssRunning, ssPaused] then
  begin
    FStatusLabel.Caption := 'Stop the simulation before loading';
    Exit;
  end;

  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Title := 'Load simulation checkpoint';
    Dialog.Filter := 'Simulation checkpoint (*.psim.json)|*.psim.json|JSON files (*.json)|*.json';
    Dialog.Options := Dialog.Options + [ofFileMustExist];
    if not Dialog.Execute then
    begin
      Dialog.Free;
      Exit;
    end;

    Checkpoint := LoadCheckpointFromFile(Dialog.FileName);
    try
      NewEngine := TSimulationEngine.Create(Checkpoint.State);
      try
        NewEngine.RestoreCheckpoint(Checkpoint);
        NewEngine.PauseOnGravitationalEncounter :=
          FPauseOnEncounterCheckBox.Checked;
        NewEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
      except
        NewEngine.Free;
        raise;
      end;

      FRefreshTimer.Enabled := False;
      FreeAndNil(FEngine);
      FEngine := NewEngine;

      FRunTimeStepDays := Checkpoint.TimeStepDays;
      if FRunTimeStepDays <= 0.0 then
        FRunTimeStepDays := 0.5;
      FRunEndTimeDays := Checkpoint.EndTimeDays;
      if FRunEndTimeDays <= Checkpoint.State.TimeDays then
        FRunEndTimeDays := Checkpoint.State.TimeDays + 365.25 * 1000.0;

      SavedRate := Checkpoint.TargetSimulationDaysPerSecond;
      if SavedRate <= 0.0 then
        FSpeedTrackBar.Position := 0
      else
        FSpeedTrackBar.Position := EnsureRange(Round(SavedRate),
          FSpeedTrackBar.Min, FSpeedTrackBar.Max);
      FTargetSimulationDaysPerSecond := FSpeedTrackBar.Position;
      FActualSimulationDaysPerSecond := 0.0;
      FDisplayedTimeDays := Checkpoint.State.TimeDays;
      FLastSpeedSampleTimeDays := FDisplayedTimeDays;
      FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
      FAdaptivePlaybackRate := Max(0.001, FTargetSimulationDaysPerSecond);
      FStartButton.Enabled := True;
      FPauseButton.Enabled := False;
      FStopButton.Enabled := False;
      FPauseButton.Caption := 'Pause';

      Snapshot := FEngine.GetSnapshot(Trajectories);
      try
        FView.UpdateState(Snapshot, Trajectories);
        UpdateDiagnostics(Snapshot, True);
        UpdateOrbitalElements(Snapshot);
      finally
        Snapshot.Free;
      end;
      FEventsDirty := True;
      FLastEventSequence := 0;
      RefreshEventJournal;
      UpdateSpeedLabel;
      UpdateStatus;
    finally
      Checkpoint.Free;
    end;
  except
    on E: Exception do
    begin
      FStatusLabel.Caption := 'Load failed: ' + E.Message;
      MessageDlg('The checkpoint could not be loaded.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
    end;
  end;
  Dialog.Free;
end;

procedure TForm1.SettingsButtonClick(Sender: TObject);
var
  HistoryDays, DistanceAU: Double;
begin
  if not Assigned(FEngine) then
    Exit;
  HistoryDays := FEngine.TrajectoryHistoryDays;
  DistanceAU := FEngine.TrajectoryDistanceAU;
  if not ExecuteTrajectorySettings(HistoryDays, DistanceAU) then
    Exit;
  FEngine.TrajectoryHistoryDays := HistoryDays;
  FEngine.TrajectoryDistanceAU := DistanceAU;
  SaveTrajectorySettings(HistoryDays, DistanceAU);
end;

procedure TForm1.ResetViewButtonClick(Sender: TObject);
begin
  FView.ResetCamera;
end;

procedure TForm1.ShowDiagnosticsWindowClick(Sender: TObject);
begin
  if Assigned(FDiagnosticsWindow) then
  begin
    FDiagnosticsWindow.Show;
    FDiagnosticsWindow.BringToFront;
  end;
end;

procedure TForm1.ShowEventsWindowClick(Sender: TObject);
begin
  if Assigned(FEventsWindow) then
  begin
    FEventsWindow.Show;
    FEventsWindow.BringToFront;
  end;
end;

procedure TForm1.AuxiliaryWindowClose(Sender: TObject;
  var Action: TCloseAction);
begin
  Action := caHide;
end;

procedure TForm1.SpeedTrackBarChange(Sender: TObject);
var
  Snapshot: TSystemState;
begin
  FTargetSimulationDaysPerSecond := FSpeedTrackBar.Position;
  if Assigned(FEngine) and
     (FEngine.Status in [ssRunning, ssPaused]) then
  begin
    FLastEncounterCheckTicks := 0;
    Snapshot := FEngine.GetSnapshot;
    try
      UpdateAdaptivePlaybackRate(Snapshot);
    finally
      Snapshot.Free;
    end;
  end;
  UpdateSpeedLabel;
  UpdateStatus;
end;

procedure TForm1.UpdateSpeedLabel;
var
  TargetText, AdaptiveText: string;
  BaseRate: Double;
begin
  if not Assigned(FSpeedTrackBar) then
    Exit;

  if FTargetSimulationDaysPerSecond <= 0.0 then
    TargetText := 'Maximum'
  else
    TargetText := Format('Target %.0f', [FTargetSimulationDaysPerSecond]);

  if FTargetSimulationDaysPerSecond <= 0.0 then
    BaseRate := 500.0
  else
    BaseRate := FTargetSimulationDaysPerSecond;
  AdaptiveText := '';
  if (FEngine <> nil) and (FEngine.Status in [ssRunning, ssPaused]) and
     (FAdaptivePlaybackRate < BaseRate * 0.98) then
    AdaptiveText := Format(' | adaptive %.2f', [FAdaptivePlaybackRate]);
  FSpeedLabel.Caption := Format('%s%s | actual %.1f days/s',
    [TargetText, AdaptiveText, FActualSimulationDaysPerSecond]);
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

procedure TForm1.UpdateAdaptivePlaybackRate(const AState: TSystemState);
const
  InfluenceThreshold = 0.01;
  PredictionHorizonDays = 365.25 * 2.0;
  MinimumRateFraction = 0.01;
  RecoveryHoldSeconds = 1.5;
  EncounterCheckIntervalSeconds = 0.2;
  SmoothingTimeSeconds = 0.75;
var
  CentralIndex, I: Integer;
  Encounters: TArray<TEncounter>;
  Encounter: TEncounter;
  CheckEncounters: Boolean;
  BaseRate, DesiredRate, EncounterRate, InfluenceRatio: Double;
  ElapsedSeconds, Alpha: Double;
  NowTicks: Int64;
begin
  if (AState = nil) or (AState.BodyCount < 3) or
     not (FEngine.Status in [ssRunning, ssPaused]) then
    Exit;

  CentralIndex := 0;
  for I := 1 to AState.BodyCount - 1 do
    if AState.MassSolar[I] > AState.MassSolar[CentralIndex] then
      CentralIndex := I;

  NowTicks := TStopwatch.GetTimeStamp;
  CheckEncounters := (FLastEncounterCheckTicks = 0) or
    ((NowTicks - FLastEncounterCheckTicks) / TStopwatch.Frequency >=
      EncounterCheckIntervalSeconds);
  if CheckEncounters then
  begin
    FLastEncounterCheckTicks := NowTicks;
    try
      Encounters := TEncounterDetector.DetectAccelerationInfluenceEncounters(
        AState, CentralIndex, InfluenceThreshold, PredictionHorizonDays);
    except
      on E: Exception do
        Encounters := nil;
    end;
  end;

  if FTargetSimulationDaysPerSecond <= 0.0 then
    BaseRate := 500.0
  else
    BaseRate := FTargetSimulationDaysPerSecond;

  DesiredRate := BaseRate;
  if CheckEncounters and (Length(Encounters) > 0) then
  begin
    for Encounter in Encounters do
    begin
      InfluenceRatio := EnsureRange(
        Encounter.PredictedInfluenceFraction / InfluenceThreshold,
        1.0, 1.0 / Sqr(MinimumRateFraction));
      EncounterRate := BaseRate * Max(MinimumRateFraction,
        1.0 / Sqrt(InfluenceRatio));
      if EncounterRate < DesiredRate then
        DesiredRate := EncounterRate;
    end;
    FLastEncounterTicks := NowTicks;
    FLastEncounterTargetRate := DesiredRate;
  end;

  if (FLastEncounterTicks <> 0) and
    ((NowTicks - FLastEncounterTicks) / TStopwatch.Frequency <
      RecoveryHoldSeconds) then
    DesiredRate := Min(BaseRate, FLastEncounterTargetRate)
  else
    FLastEncounterTicks := 0;

  ElapsedSeconds := (NowTicks - FLastAdaptiveUpdateTicks) /
    TStopwatch.Frequency;
  FLastAdaptiveUpdateTicks := NowTicks;
  if ElapsedSeconds <= 0.0 then
    Exit;

  Alpha := 1.0 - Exp(-ElapsedSeconds / SmoothingTimeSeconds);
  FAdaptivePlaybackRate := FAdaptivePlaybackRate +
    (DesiredRate - FAdaptivePlaybackRate) * Alpha;

  if FTargetSimulationDaysPerSecond <= 0.0 then
  begin
    if FAdaptivePlaybackRate >= BaseRate * 0.995 then
      FEngine.TargetSimulationDaysPerSecond := 0.0
    else
      FEngine.TargetSimulationDaysPerSecond := FAdaptivePlaybackRate;
  end
  else
    FEngine.TargetSimulationDaysPerSecond :=
      Max(0.001, FAdaptivePlaybackRate);
end;


procedure TForm1.EventPauseOptionsChange(Sender: TObject);
begin
  if not Assigned(FEngine) then
    Exit;
  FEngine.PauseOnGravitationalEncounter :=
    FPauseOnEncounterCheckBox.Checked;
  FEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
end;

procedure TForm1.EventFilterChange(Sender: TObject);
begin
  FEventsDirty := True;
  RefreshEventJournal;
end;

procedure TForm1.EventListSelectItem(Sender: TObject; Item: TListItem;
  Selected: Boolean);
begin
  if Selected then
    UpdateEventDetails;
end;

procedure TForm1.RefreshEventJournal;
const
  MaximumVisibleEvents = 2000;
var
  Events: TArray<TSystemEvent>;
  Event: TSystemEvent;
  I, FirstIndex: Integer;
  FilterText, BodyText, KindText, SequenceText: string;
  SelectedSequence: string;
  Item: TListItem;
begin
  if not Assigned(FEngine) or not Assigned(FEventList) then
    Exit;

  Events := FEngine.GetEventsSnapshot;
  if not FEventsDirty then
  begin
    if (Length(Events) = 0) and (FLastEventSequence = 0) then
      Exit;
    if (Length(Events) > 0) and
       (Events[High(Events)].Sequence = FLastEventSequence) then
      Exit;
  end;

  SelectedSequence := '';
  if Assigned(FEventList.Selected) and
     (FEventList.Selected.SubItems.Count >= 5) then
    SelectedSequence := FEventList.Selected.SubItems[4];

  FilterText := Trim(FEventBodyFilter.Text);
  FEventList.Items.BeginUpdate;
  try
    FEventList.Items.Clear;
    FirstIndex := Max(0, Length(Events) - MaximumVisibleEvents);
    for I := FirstIndex to High(Events) do
    begin
      Event := Events[I];
      case Event.Kind of
        sekGravitationalEncounter:
          begin
            KindText := 'Gravitational encounter';
            if FEventFilter.ItemIndex = 2 then
              Continue;
          end;
        sekEscapeCandidate:
          begin
            KindText := 'Escape candidate';
            if FEventFilter.ItemIndex = 1 then
              Continue;
          end;
      else
        KindText := 'Other';
      end;

      BodyText := Event.BodyNameA;
      if Event.BodyNameB <> '' then
        BodyText := BodyText + ' / ' + Event.BodyNameB;
      if (FilterText <> '') and
         (Pos(UpperCase(FilterText), UpperCase(BodyText)) = 0) then
        Continue;

      Item := FEventList.Items.Add;
      Item.Caption := FormatFloat('0.000000', Event.TimeDays);
      Item.SubItems.Add(KindText);
      Item.SubItems.Add(BodyText);
      Item.SubItems.Add(FormatFloat('0.000000E+00', Event.DistanceAU));
      Item.SubItems.Add(FormatFloat('0.000000E+00',
        Event.RelativeSpeedAUPerDay));
      SequenceText := UIntToStr(Event.Sequence);
      Item.SubItems.Add(SequenceText);
      if SequenceText = SelectedSequence then
        Item.Selected := True;
    end;
  finally
    FEventList.Items.EndUpdate;
  end;

  if Length(Events) > 0 then
    FLastEventSequence := Events[High(Events)].Sequence
  else
    FLastEventSequence := 0;
  FEventsDirty := False;
  FEventCountLabel.Caption := Format('Events: %d', [FEngine.EventCount]);
  UpdateEventDetails;
end;

procedure TForm1.UpdateEventDetails;
var
  Events: TArray<TSystemEvent>;
  Event: TSystemEvent;
  I: Integer;
  Sequence: UInt64;
  SequenceText: string;
  KindText: string;
begin
  if not Assigned(FEventList.Selected) or
     (FEventList.Selected.SubItems.Count < 5) then
  begin
    FEventDetails.Lines.Text := 'Select an event to inspect its details';
    Exit;
  end;

  SequenceText := FEventList.Selected.SubItems[4];
  if not TryStrToUInt64(SequenceText, Sequence) then
    Exit;

  Events := FEngine.GetEventsSnapshot;
  for I := 0 to High(Events) do
    if Events[I].Sequence = Sequence then
    begin
      Event := Events[I];
      case Event.Kind of
        sekGravitationalEncounter: KindText := 'Gravitational encounter';
        sekEscapeCandidate: KindText := 'Escape candidate';
      else
        KindText := 'Other';
      end;

      FEventDetails.Lines.BeginUpdate;
      try
        FEventDetails.Lines.Clear;
        FEventDetails.Lines.Add(KindText);
        FEventDetails.Lines.Add('Time: ' +
          FormatFloat('0.000000', Event.TimeDays) + ' days');
        FEventDetails.Lines.Add('Body A: ' + Event.BodyNameA +
          ' [ID ' + UIntToStr(Event.BodyIdA) + ']');
        if Event.BodyNameB <> '' then
          FEventDetails.Lines.Add('Body B: ' + Event.BodyNameB +
            ' [ID ' + UIntToStr(Event.BodyIdB) + ']');
        FEventDetails.Lines.Add('Distance: ' +
          FormatFloat('0.000000E+00', Event.DistanceAU) + ' AU');
        FEventDetails.Lines.Add('Relative speed: ' +
          FormatFloat('0.000000E+00', Event.RelativeSpeedAUPerDay) +
          ' AU/day');
        if Event.Kind = sekGravitationalEncounter then
          FEventDetails.Lines.Add('Influence: ' +
            FormatFloat('0.000000%', Event.InfluenceFraction))
        else
          FEventDetails.Lines.Add('Specific energy: ' +
            FormatFloat('0.000000E+00',
              Event.SpecificOrbitalEnergyAU2PerDay2) + ' AU^2/day^2');
        FEventDetails.Lines.Add('Sequence: ' + UIntToStr(Event.Sequence));
      finally
        FEventDetails.Lines.EndUpdate;
      end;
      Exit;
    end;

  FEventDetails.Lines.Text := 'This event is no longer retained in the journal';
end;

procedure TForm1.RefreshTimerTick(Sender: TObject);
var
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
  LStatus: TSimulationStatus;
  LNowTicks: Int64;
  LElapsedSeconds: Double;
begin
  if not Assigned(FEngine) then
    Exit;

  Snapshot := FEngine.GetSnapshot(Trajectories);
  try
    FView.UpdateState(Snapshot, Trajectories);
    FDisplayedTimeDays := Snapshot.TimeDays;
    UpdateAdaptivePlaybackRate(Snapshot);

    LNowTicks := TStopwatch.GetTimeStamp;
    LElapsedSeconds := (LNowTicks - FLastSpeedSampleTicks) /
      TStopwatch.Frequency;
    if LElapsedSeconds > 0.0 then
      FActualSimulationDaysPerSecond :=
        (Snapshot.TimeDays - FLastSpeedSampleTimeDays) / LElapsedSeconds;
    FLastSpeedSampleTicks := LNowTicks;
    FLastSpeedSampleTimeDays := Snapshot.TimeDays;
    UpdateSpeedLabel;

    UpdateDiagnostics(Snapshot);
    UpdateOrbitalElements(Snapshot);
  finally
    Snapshot.Free;
  end;

  RefreshEventJournal;
  LStatus := FEngine.Status;
  if LStatus = ssPaused then
    FPauseButton.Caption := 'Resume'
  else if LStatus = ssRunning then
    FPauseButton.Caption := 'Pause';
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
    '%s  |  Time: %.2f days  |  Steps: %s',
    [StatusText, FDisplayedTimeDays,
     FormatFloat('0', FEngine.CompletedSteps)]);
end;

end.
