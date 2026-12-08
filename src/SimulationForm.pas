unit SimulationForm;

interface

uses
  System.SysUtils,
  System.Classes,
  System.UITypes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Dialogs,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Checkpoint,
  PlanetarySystem.Simulation.Trajectories,
  PlanetarySystem.Simulation.Scenario,
  PlanetarySystem.Simulation.Persistence,
  PlanetarySystem.UI.TrajectorySettings,
  PlanetarySystem.Visualization.View2D,
  PlanetarySystem.UI.SimulationAuxiliaryForms;

type
  TSimulationForm = class(TForm)
  private
    FEngine: TSimulationEngine;
    FView: TSystemView;
    FToolbar: TPanel;
    FStartButton: TButton;
    FPauseButton: TButton;
    FStopButton: TButton;
    FSettingsButton: TButton;
    FSaveCheckpointButton: TButton;
    FLoadCheckpointButton: TButton;
    FShowInformationButton: TButton;
    FShowEventsButton: TButton;
    FInformationForm: TSimulationInformationForm;
    FEventsForm: TSimulationEventsForm;
    FSpeedLabel: TLabel;
    FSpeedTrackBar: TTrackBar;
    FStatusBar: TStatusBar;
    FRefreshTimer: TTimer;
    FScenarioJSON: string;
    FTimeStepDays: Double;
    FTimeStepDisplayUnit: TTimeStepDisplayUnit;
    FTrajectoryHistoryDays: Double;
    FTrajectoryDistanceAU: Double;
    FAdaptiveTrajectoryRecording: Boolean;
    FEncounterInfluenceThreshold: Double;
    FEncounterPredictionHorizonDays: Double;
    procedure SettingsButtonClick(Sender: TObject);
    procedure SaveCheckpointButtonClick(Sender: TObject);
    procedure LoadCheckpointButtonClick(Sender: TObject);
    procedure ShowInformationButtonClick(Sender: TObject);
    procedure ShowEventsButtonClick(Sender: TObject);
    procedure SpeedTrackBarChange(Sender: TObject);
    procedure StartButtonClick(Sender: TObject);
    procedure PauseButtonClick(Sender: TObject);
    procedure StopButtonClick(Sender: TObject);
    procedure RefreshTimerTick(Sender: TObject);
    procedure UpdateStatus;
    function SaveCheckpoint: Boolean;
    procedure FormCloseHandler(Sender: TObject; var Action: TCloseAction);
  public
    constructor CreateSimulation(AOwner: TComponent;
      const AInitialState: TSystemState; const AScenarioJSON: string);
    destructor Destroy; override;
  end;

implementation

uses
  System.Math,
  PlanetarySystem.UI.WindowPlacement;

procedure ValidateCheckpointScenario(const AScenario: TScenario;
  const AState: TSystemState);
var
  I, J, StateIndex: Integer;
  Body: TScenarioBody;
begin
  if AScenario.BodyCount <> AState.BodyCount then
    raise EConvertError.Create(
      'Checkpoint scenario and physical state have different body counts.');

  for I := 0 to AScenario.BodyCount - 1 do
  begin
    Body := AScenario.Bodies[I];
    StateIndex := -1;
    for J := 0 to AState.BodyCount - 1 do
      if AState.BodyInfo[J].Id = Body.Id then
      begin
        StateIndex := J;
        Break;
      end;

    if StateIndex < 0 then
      raise EConvertError.CreateFmt(
        'Checkpoint state does not contain scenario body ID %s.',
        [UIntToStr(UInt64(Body.Id))]);

    if (AState.BodyInfo[StateIndex].Name <> Body.Name) or
       (AState.BodyInfo[StateIndex].Kind <> Body.Kind) or
       (AState.MassSolar[StateIndex] <> Body.MassSolar) or
       (AState.RadiusAU[StateIndex] <> Body.PhysicalRadiusAU) then
      raise EConvertError.CreateFmt(
        'Checkpoint physical data does not match scenario body ID %s.',
        [UIntToStr(UInt64(Body.Id))]);
  end;
end;

var
  SimulationWindowSequence: Integer = 0;

constructor TSimulationForm.CreateSimulation(AOwner: TComponent;
  const AInitialState: TSystemState; const AScenarioJSON: string);
var
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
  TargetDaysPerSecond: Double;
begin
  inherited CreateNew(AOwner);
  Inc(SimulationWindowSequence);
  Caption := Format('Simulation %d', [SimulationWindowSequence]);
  Position := poDesigned;
  Width := 1000;
  Height := 700;
  FScenarioJSON := AScenarioJSON;
  LoadTimeStepSettings(FTimeStepDays, FTimeStepDisplayUnit);
  LoadTrajectorySettings(FTrajectoryHistoryDays, FTrajectoryDistanceAU,
    FAdaptiveTrajectoryRecording);
  LoadEncounterSettings(FEncounterInfluenceThreshold,
    FEncounterPredictionHorizonDays);
  TargetDaysPerSecond := 60.0;
  OnClose := FormCloseHandler;

  FToolbar := TPanel.Create(Self);
  FToolbar.Parent := Self;
  FToolbar.Align := alTop;
  FToolbar.Height := 44;
  FToolbar.BevelOuter := bvNone;

  FStartButton := TButton.Create(Self);
  FStartButton.Parent := FToolbar;
  FStartButton.SetBounds(8, 6, 70, 30);
  FStartButton.Caption := 'Start';
  FStartButton.Enabled := False;
  FStartButton.OnClick := StartButtonClick;

  FPauseButton := TButton.Create(Self);
  FPauseButton.Parent := FToolbar;
  FPauseButton.SetBounds(84, 6, 70, 30);
  FPauseButton.Caption := 'Pause';
  FPauseButton.OnClick := PauseButtonClick;

  FStopButton := TButton.Create(Self);
  FStopButton.Parent := FToolbar;
  FStopButton.SetBounds(160, 6, 70, 30);
  FStopButton.Caption := 'Stop';
  FStopButton.OnClick := StopButtonClick;

  FSettingsButton := TButton.Create(Self);
  FSettingsButton.Parent := FToolbar;
  FSettingsButton.SetBounds(238, 6, 78, 30);
  FSettingsButton.Caption := 'Settings';
  FSettingsButton.OnClick := SettingsButtonClick;

  FSaveCheckpointButton := TButton.Create(Self);
  FSaveCheckpointButton.Parent := FToolbar;
  FSaveCheckpointButton.SetBounds(322, 6, 112, 30);
  FSaveCheckpointButton.Caption := 'Save checkpoint';
  FSaveCheckpointButton.OnClick := SaveCheckpointButtonClick;

  FLoadCheckpointButton := TButton.Create(Self);
  FLoadCheckpointButton.Parent := FToolbar;
  FLoadCheckpointButton.SetBounds(440, 6, 112, 30);
  FLoadCheckpointButton.Caption := 'Load checkpoint';
  FLoadCheckpointButton.OnClick := LoadCheckpointButtonClick;

  FShowInformationButton := TButton.Create(Self);
  FShowInformationButton.Parent := FToolbar;
  FShowInformationButton.SetBounds(562, 6, 90, 30);
  FShowInformationButton.Caption := 'Information';
  FShowInformationButton.OnClick := ShowInformationButtonClick;

  FShowEventsButton := TButton.Create(Self);
  FShowEventsButton.Parent := FToolbar;
  FShowEventsButton.SetBounds(658, 6, 70, 30);
  FShowEventsButton.Caption := 'Events';
  FShowEventsButton.OnClick := ShowEventsButtonClick;

  FSpeedLabel := TLabel.Create(Self);
  FSpeedLabel.Parent := FToolbar;
  FSpeedLabel.SetBounds(736, 8, 94, 26);
  FSpeedLabel.Layout := tlCenter;
  FSpeedLabel.Caption := 'Speed: ' + FormatFloat('0', TargetDaysPerSecond) + ' d/s';

  FSpeedTrackBar := TTrackBar.Create(Self);
  FSpeedTrackBar.Parent := FToolbar;
  FSpeedTrackBar.SetBounds(830, 4, 155, 34);
  FSpeedTrackBar.Min := 0;
  FSpeedTrackBar.Max := 500;
  FSpeedTrackBar.Frequency := 50;
  FSpeedTrackBar.Position := EnsureRange(Round(TargetDaysPerSecond), 0, 500);
  FSpeedTrackBar.ShowHint := True;
  FSpeedTrackBar.Hint := 'Simulated days per real second';
  FSpeedTrackBar.OnChange := SpeedTrackBarChange;

  FStatusBar := TStatusBar.Create(Self);
  FStatusBar.Parent := Self;
  FStatusBar.Align := alBottom;
  FStatusBar.SimplePanel := True;

  FView := TSystemView.Create(Self);
  FView.Parent := Self;
  FView.Align := alClient;

  FRefreshTimer := TTimer.Create(Self);
  FRefreshTimer.Enabled := False;
  FRefreshTimer.Interval := 33;
  FRefreshTimer.OnTimer := RefreshTimerTick;

  FEngine := TSimulationEngine.Create(AInitialState);
  try
    FEngine.TargetSimulationDaysPerSecond := TargetDaysPerSecond;
    FEngine.TrajectoryHistoryDays := FTrajectoryHistoryDays;
    FEngine.TrajectoryDistanceAU := FTrajectoryDistanceAU;
    FEngine.AdaptiveTrajectoryRecording := FAdaptiveTrajectoryRecording;
    FEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
    FEngine.EncounterPredictionHorizonDays := FEncounterPredictionHorizonDays;

    Snapshot := FEngine.GetSnapshot(Trajectories);
    try
      FView.UpdateState(Snapshot, Trajectories, FEngine.TrajectoryHistoryDays);
      FInformationForm := TSimulationInformationForm.CreateForSimulation(
        Self, SimulationWindowSequence);
      FInformationForm.UpdateState(Snapshot, True);
    finally
      Snapshot.Free;
    end;
    FEventsForm := TSimulationEventsForm.CreateForSimulation(
      Self, FEngine, SimulationWindowSequence);

    RestoreWindowPlacement(Self, 'Simulation', 1000, 700);
    if SimulationWindowSequence > 1 then
    begin
      Left := Left + 28 * (SimulationWindowSequence - 1);
      Top := Top + 28 * (SimulationWindowSequence - 1);
    end;

    FEngine.Start(FTimeStepDays);
    FRefreshTimer.Enabled := True;
    FPauseButton.Enabled := True;
    FStopButton.Enabled := True;
    UpdateStatus;
  except
    FreeAndNil(FEngine);
    raise;
  end;
end;

destructor TSimulationForm.Destroy;
begin
  if Assigned(FRefreshTimer) then
    FRefreshTimer.Enabled := False;
  if Assigned(FEngine) then
  begin
    FEngine.Stop;
    FreeAndNil(FEngine);
  end;
  SaveWindowPlacement(Self, 'Simulation');
  inherited;
end;

procedure TSimulationForm.StartButtonClick(Sender: TObject);
begin
  if Assigned(FEngine) and (FEngine.Status = ssIdle) then
  begin
    FEngine.Start(FTimeStepDays);
    FRefreshTimer.Enabled := True;
    FStartButton.Enabled := False;
    FPauseButton.Enabled := True;
    FStopButton.Enabled := True;
    UpdateStatus;
  end;
end;

procedure TSimulationForm.PauseButtonClick(Sender: TObject);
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

procedure TSimulationForm.StopButtonClick(Sender: TObject);
begin
  if Assigned(FEngine) then
    FEngine.Stop;
  RefreshTimerTick(nil);
end;

procedure TSimulationForm.RefreshTimerTick(Sender: TObject);
var
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
  LStatus: TSimulationStatus;
  StatusText: string;
  DisplayedTimeDays: Double;
begin
  if not Assigned(FEngine) then
    Exit;
  Snapshot := FEngine.GetSnapshot(Trajectories);
  try
    FView.UpdateState(Snapshot, Trajectories, FEngine.TrajectoryHistoryDays);
    DisplayedTimeDays := Snapshot.TimeDays;
  finally
    Snapshot.Free;
  end;

  if Assigned(FInformationForm) and FInformationForm.Visible then
  begin
    Snapshot := FEngine.GetSnapshot;
    try
      FInformationForm.UpdateState(Snapshot);
    finally
      Snapshot.Free;
    end;
  end;
  if Assigned(FEventsForm) and FEventsForm.Visible then
    FEventsForm.RefreshEvents;

  LStatus := FEngine.Status;
  if LStatus = ssPaused then
    FPauseButton.Caption := 'Resume'
  else if LStatus = ssRunning then
    FPauseButton.Caption := 'Pause';
  if LStatus in [ssCompleted, ssStopped, ssFailed] then
  begin
    FRefreshTimer.Enabled := False;
    FPauseButton.Enabled := False;
    FStopButton.Enabled := False;
  end;
  case LStatus of
    ssIdle: StatusText := 'Ready';
    ssRunning: StatusText := 'Running';
    ssPaused: StatusText := 'Paused';
    ssCompleted: StatusText := 'Completed';
    ssStopped: StatusText := 'Stopped';
    ssFailed: StatusText := 'Failed: ' + FEngine.ErrorMessage;
  else
    StatusText := 'Unknown';
  end;
  FStatusBar.SimpleText := Format('%s | Time: %.2f days | Steps: %s',
    [StatusText, DisplayedTimeDays, FormatFloat('0', FEngine.CompletedSteps)]);
end;

procedure TSimulationForm.UpdateStatus;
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
  FStatusBar.SimpleText := StatusText;
end;

procedure TSimulationForm.SettingsButtonClick(Sender: TObject);
begin
  if not ExecuteTrajectorySettings(FTrajectoryHistoryDays,
    FTrajectoryDistanceAU, FTimeStepDays, FEncounterInfluenceThreshold,
    FEncounterPredictionHorizonDays, FAdaptiveTrajectoryRecording,
    FTimeStepDisplayUnit) then
    Exit;

  FEngine.TimeStepDays := FTimeStepDays;
  FEngine.TrajectoryHistoryDays := FTrajectoryHistoryDays;
  FEngine.TrajectoryDistanceAU := FTrajectoryDistanceAU;
  FEngine.AdaptiveTrajectoryRecording := FAdaptiveTrajectoryRecording;
  FEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
  FEngine.EncounterPredictionHorizonDays := FEncounterPredictionHorizonDays;

  SaveTrajectorySettings(FTrajectoryHistoryDays, FTrajectoryDistanceAU,
    FAdaptiveTrajectoryRecording);
  SaveTimeStepSettings(FTimeStepDays, FTimeStepDisplayUnit);
  SaveEncounterSettings(FEncounterInfluenceThreshold,
    FEncounterPredictionHorizonDays);
end;

procedure TSimulationForm.SaveCheckpointButtonClick(Sender: TObject);
begin
  try
    if SaveCheckpoint then
      FStatusBar.SimpleText := 'Checkpoint saved';
  except
    on E: Exception do
      MessageDlg('The checkpoint could not be saved.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
end;

function TSimulationForm.SaveCheckpoint: Boolean;
var
  Dialog: TSaveDialog;
  Checkpoint: TSimulationCheckpoint;
begin
  Result := False;
  Dialog := TSaveDialog.Create(Self);
  try
    Dialog.Title := 'Save simulation checkpoint';
    Dialog.Filter := 'Simulation checkpoint (*.psim.json)|*.psim.json|JSON files (*.json)|*.json';
    Dialog.DefaultExt := 'psim.json';
    Dialog.FileName := 'simulation.psim.json';
    if not Dialog.Execute then
      Exit;

    Checkpoint := FEngine.CreateCheckpoint;
    try
      Checkpoint.ScenarioJSON := FScenarioJSON;
      SaveCheckpointToFile(Checkpoint, Dialog.FileName);
    finally
      Checkpoint.Free;
    end;
    Result := True;
  finally
    Dialog.Free;
  end;
end;

procedure TSimulationForm.LoadCheckpointButtonClick(Sender: TObject);
var
  Dialog: TOpenDialog;
  Checkpoint: TSimulationCheckpoint;
  NewEngine: TSimulationEngine;
  LoadedScenario: TScenario;
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
  SavedRate: Double;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    try
      Dialog.Title := 'Load simulation checkpoint';
      Dialog.Filter := 'Simulation checkpoint (*.psim.json)|*.psim.json|JSON files (*.json)|*.json';
      Dialog.Options := Dialog.Options + [ofFileMustExist];
      if not Dialog.Execute then
        Exit;

      Checkpoint := LoadCheckpointFromFile(Dialog.FileName);
      try
        LoadedScenario := TScenario.FromJSON(Checkpoint.ScenarioJSON);
        try
          ValidateCheckpointScenario(LoadedScenario, Checkpoint.State);

          NewEngine := TSimulationEngine.Create(Checkpoint.State);
          try
            NewEngine.RestoreCheckpoint(Checkpoint);
            NewEngine.AdaptiveTrajectoryRecording := FAdaptiveTrajectoryRecording;
            NewEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
            NewEngine.EncounterPredictionHorizonDays :=
              FEncounterPredictionHorizonDays;
          except
            NewEngine.Free;
            raise;
          end;

          FRefreshTimer.Enabled := False;
          FEngine.Stop;
          FreeAndNil(FEngine);
          FEngine := NewEngine;
          if Assigned(FEventsForm) then
            FEventsForm.Engine := FEngine;
          FScenarioJSON := Checkpoint.ScenarioJSON;
          FTimeStepDays := Checkpoint.TimeStepDays;
          FTrajectoryHistoryDays := Checkpoint.TrajectoryHistoryDays;
          FTrajectoryDistanceAU := Checkpoint.TrajectoryDistanceAU;
          SavedRate := Checkpoint.TargetSimulationDaysPerSecond;
          FSpeedTrackBar.Position := EnsureRange(Round(SavedRate),
            FSpeedTrackBar.Min, FSpeedTrackBar.Max);
          FEngine.TargetSimulationDaysPerSecond := FSpeedTrackBar.Position;

          Snapshot := FEngine.GetSnapshot(Trajectories);
          try
            FView.UpdateState(Snapshot, Trajectories,
              FEngine.TrajectoryHistoryDays);
            if Assigned(FInformationForm) then
              FInformationForm.UpdateState(Snapshot, True);
          finally
            Snapshot.Free;
          end;

          FEngine.Start(FTimeStepDays);
          FRefreshTimer.Enabled := True;
          FStartButton.Enabled := False;
          FPauseButton.Enabled := True;
          FPauseButton.Caption := 'Pause';
          FStopButton.Enabled := True;
          UpdateStatus;
        finally
          LoadedScenario.Free;
        end;
      finally
        Checkpoint.Free;
      end;
    except
      on E: Exception do
        MessageDlg('The checkpoint could not be loaded.' + sLineBreak +
          E.Message, mtError, [mbOK], 0);
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TSimulationForm.ShowInformationButtonClick(Sender: TObject);
var
  Snapshot: TSystemState;
begin
  if not Assigned(FInformationForm) then
    Exit;
  Snapshot := FEngine.GetSnapshot;
  try
    FInformationForm.UpdateState(Snapshot);
  finally
    Snapshot.Free;
  end;
  FInformationForm.Show;
  FInformationForm.BringToFront;
end;

procedure TSimulationForm.ShowEventsButtonClick(Sender: TObject);
begin
  if not Assigned(FEventsForm) then
    Exit;
  FEventsForm.RefreshEvents;
  FEventsForm.Show;
  FEventsForm.BringToFront;
end;

procedure TSimulationForm.SpeedTrackBarChange(Sender: TObject);
begin
  if not Assigned(FEngine) then
    Exit;
  FEngine.TargetSimulationDaysPerSecond := FSpeedTrackBar.Position;
  FSpeedLabel.Caption := 'Speed: ' +
    FormatFloat('0', FSpeedTrackBar.Position) + ' d/s';
end;

procedure TSimulationForm.FormCloseHandler(Sender: TObject;
  var Action: TCloseAction);
var
  Choice: Integer;
begin
  Choice := MessageDlg(
    'Save a checkpoint before closing this simulation?',
    mtConfirmation, [mbYes, mbNo, mbCancel], 0);
  case Choice of
    mrYes:
      begin
        try
          if not SaveCheckpoint then
          begin
            Action := caNone;
            Exit;
          end;
        except
          on E: Exception do
          begin
            MessageDlg('The checkpoint could not be saved.' + sLineBreak +
              E.Message, mtError, [mbOK], 0);
            Action := caNone;
            Exit;
          end;
        end;
        Action := caFree;
      end;
    mrNo:
      Action := caFree;
  else
    Action := caNone;
  end;
end;

end.
