unit SimulationForm;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Dialogs,
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Trajectories,
  PlanetarySystem.UI.TrajectorySettings,
  PlanetarySystem.Visualization.View2D;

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
    FSpeedLabel: TLabel;
    FSpeedTrackBar: TTrackBar;
    FStatusBar: TStatusBar;
    FRefreshTimer: TTimer;
    FTimeStepDays: Double;
    FTimeStepDisplayUnit: TTimeStepDisplayUnit;
    FTrajectoryHistoryDays: Double;
    FTrajectoryDistanceAU: Double;
    FAdaptiveTrajectoryRecording: Boolean;
    FEncounterInfluenceThreshold: Double;
    FEncounterPredictionHorizonDays: Double;
    procedure SettingsButtonClick(Sender: TObject);
    procedure SpeedTrackBarChange(Sender: TObject);
    procedure StartButtonClick(Sender: TObject);
    procedure PauseButtonClick(Sender: TObject);
    procedure StopButtonClick(Sender: TObject);
    procedure RefreshTimerTick(Sender: TObject);
    procedure UpdateStatus;
    procedure FormCloseHandler(Sender: TObject; var Action: TCloseAction);
  public
    constructor CreateSimulation(AOwner: TComponent;
      const AInitialState: TSystemState; const ATimeStepDays,
      ATargetDaysPerSecond, ATrajectoryHistoryDays, ATrajectoryDistanceAU: Double;
      const AAdaptiveTrajectoryRecording: Boolean;
      const AEncounterInfluenceThreshold,
      AEncounterPredictionHorizonDays: Double;
      const ATimeStepDisplayUnit: TTimeStepDisplayUnit);
    destructor Destroy; override;
  end;

implementation

uses
  System.Math,
  PlanetarySystem.UI.WindowPlacement;

var
  SimulationWindowSequence: Integer = 0;

constructor TSimulationForm.CreateSimulation(AOwner: TComponent;
  const AInitialState: TSystemState; const ATimeStepDays,
  ATargetDaysPerSecond, ATrajectoryHistoryDays, ATrajectoryDistanceAU: Double;
  const AAdaptiveTrajectoryRecording: Boolean;
  const AEncounterInfluenceThreshold,
  AEncounterPredictionHorizonDays: Double;
  const ATimeStepDisplayUnit: TTimeStepDisplayUnit);
var
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
begin
  inherited CreateNew(AOwner);
  Inc(SimulationWindowSequence);
  Caption := Format('Simulation %d', [SimulationWindowSequence]);
  Position := poDesigned;
  Width := 1000;
  Height := 700;
  FTimeStepDays := ATimeStepDays;
  FTimeStepDisplayUnit := ATimeStepDisplayUnit;
  FTrajectoryHistoryDays := ATrajectoryHistoryDays;
  FTrajectoryDistanceAU := ATrajectoryDistanceAU;
  FAdaptiveTrajectoryRecording := AAdaptiveTrajectoryRecording;
  FEncounterInfluenceThreshold := AEncounterInfluenceThreshold;
  FEncounterPredictionHorizonDays := AEncounterPredictionHorizonDays;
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

  FSpeedLabel := TLabel.Create(Self);
  FSpeedLabel.Parent := FToolbar;
  FSpeedLabel.SetBounds(326, 8, 118, 26);
  FSpeedLabel.Layout := tlCenter;
  FSpeedLabel.Caption := 'Speed: ' + FormatFloat('0', ATargetDaysPerSecond) + ' d/s';

  FSpeedTrackBar := TTrackBar.Create(Self);
  FSpeedTrackBar.Parent := FToolbar;
  FSpeedTrackBar.SetBounds(446, 4, 220, 34);
  FSpeedTrackBar.Min := 0;
  FSpeedTrackBar.Max := 500;
  FSpeedTrackBar.Frequency := 50;
  FSpeedTrackBar.Position := EnsureRange(Round(ATargetDaysPerSecond), 0, 500);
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
    FEngine.TargetSimulationDaysPerSecond := ATargetDaysPerSecond;
    FEngine.TimeStepDays := FTimeStepDays;
  FEngine.TrajectoryHistoryDays := FTrajectoryHistoryDays;
    FEngine.TrajectoryDistanceAU := FTrajectoryDistanceAU;
    FEngine.AdaptiveTrajectoryRecording := FAdaptiveTrajectoryRecording;
    FEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
    FEngine.EncounterPredictionHorizonDays := FEncounterPredictionHorizonDays;

    Snapshot := FEngine.GetSnapshot(Trajectories);
    try
      FView.UpdateState(Snapshot, Trajectories, FEngine.TrajectoryHistoryDays);
    finally
      Snapshot.Free;
    end;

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
  if FEngine.Status in [ssRunning, ssPaused] then
    FStatusBar.SimpleText := StatusText;
end;

procedure TSimulationForm.SettingsButtonClick(Sender: TObject);
begin
  if not ExecuteTrajectorySettings(FTrajectoryHistoryDays,
    FTrajectoryDistanceAU, FTimeStepDays, FEncounterInfluenceThreshold,
    FEncounterPredictionHorizonDays, FAdaptiveTrajectoryRecording,
    FTimeStepDisplayUnit) then
    Exit;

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
begin
  Action := caFree;
end;

end.
