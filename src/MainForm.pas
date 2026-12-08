unit MainForm;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Graphics,
  Vcl.Dialogs,
  Vcl.Menus,
  PlanetarySystem.UI.WindowPlacement,
  SimulationForm,
  PlanetarySystem.UI.TrajectorySettings,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Scenario,
  PlanetarySystem.Simulation.ScenarioPersistence,
  PlanetarySystem.Simulation.InitialState,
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
    FEditorState: TSystemState;
    FScenario: TScenario;
    FMainPlacementRestored: Boolean;
    FView: TSystemView;
    FDiagnosticsWindow: TForm;
    FEventsWindow: TForm;
    FShowDiagnosticsButton: TButton;
    FShowEventsButton: TButton;
    FSaveButton: TButton;
    FLoadButton: TButton;
    FMainMenu: TMainMenu;
    FFileMenu: TMenuItem;
    FNewScenarioMenuItem: TMenuItem;
    FOpenScenarioMenuItem: TMenuItem;
    FSaveScenarioMenuItem: TMenuItem;
    FRunSimulationMenuItem: TMenuItem;
    FSaveCheckpointMenuItem: TMenuItem;
    FLoadCheckpointMenuItem: TMenuItem;
    FScenarioFileName: string;
    FScenarioModified: Boolean;
    FSettingsButton: TButton;
    FRunTimeStepDays: Double;
    FTimeStepDisplayUnit: TTimeStepDisplayUnit;
    FEncounterInfluenceThreshold: Double;
    FEncounterPredictionHorizonDays: Double;
    FToolbar: TPanel;
    FMainContentPanel: TPanel;
    FObjectPanel: TPanel;
    FWorkspaceSplitter: TSplitter;
    FObjectTree: TTreeView;
    FObjectTreePopup: TPopupMenu;
    FWorkspacePopup: TPopupMenu;
    FWorkspacePropertiesMenuItem: TMenuItem;
    FWorkspaceVisibilityMenuItem: TMenuItem;
    FWorkspaceDeleteMenuItem: TMenuItem;
    FWorkspaceResetViewMenuItem: TMenuItem;
    FWorkspaceCreateStarMenuItem: TMenuItem;
    FWorkspaceCreatePlanetMenuItem: TMenuItem;
    FCreatePlanetMode: Boolean;
    FWorkspacePopupBodyIndex: Integer;
    FPropertiesMenuItem: TMenuItem;
    FVisibilityMenuItem: TMenuItem;
    FDeleteMenuItem: TMenuItem;
    FCreateSatelliteMenuItem: TMenuItem;
    FCenterViewMenuItem: TMenuItem;
    FPopupBodyIndex: Integer;
    FCreateSatelliteMode: Boolean;
    FSatelliteParentIndex: Integer;
    FStatusBar: TStatusBar;
    FUpdatingObjectSelection: Boolean;
    FStartButton: TButton;
    FPauseButton: TButton;
    FStopButton: TButton;
    FResetViewButton: TButton;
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
    procedure StartButtonClick(Sender: TObject);
    procedure PauseButtonClick(Sender: TObject);
    procedure StopButtonClick(Sender: TObject);
    procedure ResetViewButtonClick(Sender: TObject);
    procedure ShowDiagnosticsWindowClick(Sender: TObject);
    procedure ShowEventsWindowClick(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure LoadButtonClick(Sender: TObject);
    procedure NewScenarioClick(Sender: TObject);
    procedure OpenScenarioClick(Sender: TObject);
    procedure SaveScenarioClick(Sender: TObject);
    procedure RunSimulationClick(Sender: TObject);
    function SaveScenarioDocument: Boolean;
    function ConfirmScenarioReplacement: Boolean;
    procedure ApplyScenarioDocument(AScenario: TScenario;
      const AFileName: string);
    procedure MarkScenarioModified;
    procedure UpdateScenarioDocumentCaption;
    procedure SettingsButtonClick(Sender: TObject);
    procedure AuxiliaryWindowClose(Sender: TObject; var Action: TCloseAction);
    procedure SpeedTrackBarChange(Sender: TObject);
    procedure UpdateSpeedLabel;
    procedure RefreshTimerTick(Sender: TObject);
    procedure EventFilterChange(Sender: TObject);
    procedure EventPauseOptionsChange(Sender: TObject);
    procedure EventListSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure RefreshEventJournal;
    procedure UpdateEventDetails;
    procedure UpdateStatus;
    procedure ObjectTreeChange(Sender: TObject; Node: TTreeNode);
    procedure ObjectTreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ObjectTreePopupPopup(Sender: TObject);
    procedure ObjectTreeShowHideClick(Sender: TObject);
    procedure ObjectTreeCenterViewClick(Sender: TObject);
    procedure ViewContextMenuRequested(Sender: TObject; X, Y: Integer);
    procedure WorkspacePopupPopup(Sender: TObject);
    procedure WorkspaceShowHideClick(Sender: TObject);
    procedure WorkspaceResetViewClick(Sender: TObject);
    procedure WorkspaceCreateCentralStarClick(Sender: TObject);
    procedure WorkspaceCreatePlanetClick(Sender: TObject);
    procedure WorkspaceCreateSatelliteClick(Sender: TObject);
    procedure EditBodyPropertiesClick(Sender: TObject);
    procedure WorkspaceClicked(Sender: TObject; AWorldX, AWorldY: Double);
    procedure CreatePlanetAt(const AWorldX, AWorldY: Double);
    procedure CreateSatelliteAt(const AWorldX, AWorldY: Double);
    procedure RebuildEngineFromScenario;
    function ScenarioMatchesEditorState: Boolean;
    procedure ViewBodySelected(Sender: TObject; ABodyIndex: Integer);
    procedure SetStatusMessage(const AText: string);
    procedure UpdateDiagnostics(const AState: TSystemState;
      const ASetReference: Boolean = False);
    procedure UpdateOrbitalElements(const AState: TSystemState);
    procedure PopulateObjectTree;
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

procedure ValidateScenarioAgainstCheckpoint(const AScenario: TScenario;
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
  FreeAndNil(FEditorState);
  FreeAndNil(FScenario);
  inherited;
end;

procedure TForm1.PopulateObjectTree;
var
  RootNode, ParentNode: TTreeNode;
  BodyNodes: TArray<TTreeNode>;
  Body, ParentBody: TScenarioBody;
  I, J, ParentIndex: Integer;
  BodyName: string;
begin
  if not Assigned(FScenario) or not Assigned(FObjectTree) then
    Exit;

  SetLength(BodyNodes, FScenario.BodyCount);
  FObjectTree.Items.BeginUpdate;
  try
    FObjectTree.Items.Clear;
    RootNode := FObjectTree.Items.Add(nil, 'System');

    for I := 0 to FScenario.GroupCount - 1 do
    begin
      ParentNode := FObjectTree.Items.AddChild(
        RootNode, FScenario.Groups[I].Name);
      ParentNode.Expand(False);
    end;

    for I := 0 to FScenario.BodyCount - 1 do
    begin
      Body := FScenario.Bodies[I];
      if Body.Kind = bkNaturalSatellite then
        Continue;

      BodyName := Body.Name;
      if BodyName = '' then
        BodyName := Format('Body %d', [I + 1]);

      ParentNode := RootNode;
      if Body.Kind <> bkStar then
        for J := 0 to FScenario.GroupCount - 1 do
          if FScenario.Groups[J].Id = Body.GroupId then
          begin
            ParentNode := RootNode.GetFirstChild;
            while (ParentNode <> nil) and
              (ParentNode.Text <> FScenario.Groups[J].Name) do
              ParentNode := ParentNode.GetNextSibling;
            Break;
          end;

      BodyNodes[I] := FObjectTree.Items.AddChild(ParentNode, BodyName);
      BodyNodes[I].Data := Pointer(NativeInt(I + 1));
    end;

    for I := 0 to FScenario.BodyCount - 1 do
    begin
      Body := FScenario.Bodies[I];
      if Body.Kind <> bkNaturalSatellite then
        Continue;

      ParentIndex := -1;
      ParentBody := FScenario.FindBody(Body.ParentBodyId);
      if ParentBody <> nil then
        for J := 0 to FScenario.BodyCount - 1 do
          if FScenario.Bodies[J].Id = ParentBody.Id then
          begin
            ParentIndex := J;
            Break;
          end;

      ParentNode := RootNode;
      if (ParentIndex >= 0) and (BodyNodes[ParentIndex] <> nil) then
        ParentNode := BodyNodes[ParentIndex];

      BodyName := Body.Name;
      if BodyName = '' then
        BodyName := Format('Body %d', [I + 1]);

      BodyNodes[I] := FObjectTree.Items.AddChild(ParentNode, BodyName);
      BodyNodes[I].Data := Pointer(NativeInt(I + 1));
    end;

    RootNode.Expand(False);
  finally
    FObjectTree.Items.EndUpdate;
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  InitialState: TSystemState;
  TrajectoryHistoryDays, TrajectoryDistanceAU: Double;
  AdaptiveTrajectoryRecording: Boolean;
  EncounterInfluenceThreshold, EncounterPredictionHorizonDays: Double;
  SeparatorMenuItem: TMenuItem;
begin
  Caption := 'Planetary System Simulator';
  Position := poDesigned;

  FMainMenu := TMainMenu.Create(Self);
  FFileMenu := TMenuItem.Create(FMainMenu);
  FFileMenu.Caption := '&File';
  FMainMenu.Items.Add(FFileMenu);
  FNewScenarioMenuItem := TMenuItem.Create(FMainMenu);
  FNewScenarioMenuItem.Caption := '&New scenario';
  FNewScenarioMenuItem.ShortCut := ShortCut(Ord('N'), [ssCtrl]);
  FNewScenarioMenuItem.OnClick := NewScenarioClick;
  FFileMenu.Add(FNewScenarioMenuItem);
  FOpenScenarioMenuItem := TMenuItem.Create(FMainMenu);
  FOpenScenarioMenuItem.Caption := '&Open scenario...';
  FOpenScenarioMenuItem.ShortCut := ShortCut(Ord('O'), [ssCtrl]);
  FOpenScenarioMenuItem.OnClick := OpenScenarioClick;
  FFileMenu.Add(FOpenScenarioMenuItem);
  FSaveScenarioMenuItem := TMenuItem.Create(FMainMenu);
  FSaveScenarioMenuItem.Caption := '&Save scenario';
  FSaveScenarioMenuItem.ShortCut := ShortCut(Ord('S'), [ssCtrl]);
  FSaveScenarioMenuItem.OnClick := SaveScenarioClick;
  FFileMenu.Add(FSaveScenarioMenuItem);
  FRunSimulationMenuItem := TMenuItem.Create(FMainMenu);
  FRunSimulationMenuItem.Caption := 'Run simulation in new window';
  FRunSimulationMenuItem.OnClick := RunSimulationClick;
  FFileMenu.Add(FRunSimulationMenuItem);
  SeparatorMenuItem := TMenuItem.Create(FMainMenu);
  SeparatorMenuItem.Caption := '-';
  FFileMenu.Add(SeparatorMenuItem);
  FSaveCheckpointMenuItem := TMenuItem.Create(FMainMenu);
  FSaveCheckpointMenuItem.Caption := 'Save simulation checkpoint...';
  FSaveCheckpointMenuItem.OnClick := SaveButtonClick;
  FFileMenu.Add(FSaveCheckpointMenuItem);
  FLoadCheckpointMenuItem := TMenuItem.Create(FMainMenu);
  FLoadCheckpointMenuItem.Caption := 'Load simulation checkpoint...';
  FLoadCheckpointMenuItem.OnClick := LoadButtonClick;
  FFileMenu.Add(FLoadCheckpointMenuItem);
  Menu := FMainMenu;
  FScenarioFileName := '';
  FScenarioModified := False;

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
  FToolbar.Height := 44;
  FToolbar.BevelOuter := bvNone;
  FToolbar.ParentBackground := False;
  FToolbar.Color := clBtnFace;

  FStartButton := TButton.Create(Self);
  FStartButton.Parent := FToolbar;
  FStartButton.SetBounds(8, 6, 64, 30);
  FStartButton.Caption := 'Start';
  FStartButton.OnClick := StartButtonClick;

  FPauseButton := TButton.Create(Self);
  FPauseButton.Parent := FToolbar;
  FPauseButton.SetBounds(76, 6, 64, 30);
  FPauseButton.Caption := 'Pause';
  FPauseButton.Enabled := False;
  FPauseButton.OnClick := PauseButtonClick;

  FStopButton := TButton.Create(Self);
  FStopButton.Parent := FToolbar;
  FStopButton.SetBounds(144, 6, 60, 30);
  FStopButton.Caption := 'Stop';
  FStopButton.Enabled := False;
  FStopButton.OnClick := StopButtonClick;

  FResetViewButton := TButton.Create(Self);
  FResetViewButton.Parent := FToolbar;
  FResetViewButton.SetBounds(208, 6, 90, 30);
  FResetViewButton.Caption := 'Reset view';
  FResetViewButton.OnClick := ResetViewButtonClick;

  FShowDiagnosticsButton := TButton.Create(Self);
  FShowDiagnosticsButton.Parent := FToolbar;
  FShowDiagnosticsButton.SetBounds(302, 6, 90, 30);
  FShowDiagnosticsButton.Caption := 'Diagnostics';
  FShowDiagnosticsButton.OnClick := ShowDiagnosticsWindowClick;

  FShowEventsButton := TButton.Create(Self);
  FShowEventsButton.Parent := FToolbar;
  FShowEventsButton.SetBounds(396, 6, 60, 30);
  FShowEventsButton.Caption := 'Events';
  FShowEventsButton.OnClick := ShowEventsWindowClick;

  FSaveButton := TButton.Create(Self);
  FSaveButton.Parent := FToolbar;
  FSaveButton.SetBounds(460, 6, 80, 30);
  FSaveButton.Caption := 'Save state';
  FSaveButton.OnClick := SaveButtonClick;

  FLoadButton := TButton.Create(Self);
  FLoadButton.Parent := FToolbar;
  FLoadButton.SetBounds(544, 6, 80, 30);
  FLoadButton.Caption := 'Load state';
  FLoadButton.OnClick := LoadButtonClick;

  FSettingsButton := TButton.Create(Self);
  FSettingsButton.Parent := FToolbar;
  FSettingsButton.SetBounds(628, 6, 72, 30);
  FSettingsButton.Caption := 'Settings';
  FSettingsButton.OnClick := SettingsButtonClick;

  FSpeedLabel := TLabel.Create(Self);
  FSpeedLabel.Parent := FToolbar;
  FSpeedLabel.SetBounds(708, 8, 140, 26);
  FSpeedLabel.Anchors := [akTop, akRight];
  FSpeedLabel.Layout := tlCenter;
  FSpeedLabel.Caption := 'Simulation speed';

  FSpeedTrackBar := TTrackBar.Create(Self);
  FSpeedTrackBar.Parent := FToolbar;
  FSpeedTrackBar.SetBounds(850, 4, 220, 34);
  FSpeedTrackBar.Anchors := [akTop, akRight];
  FSpeedTrackBar.Min := 0;
  FSpeedTrackBar.Max := 500;
  FSpeedTrackBar.Frequency := 50;
  FSpeedTrackBar.Position := 60;
  FSpeedTrackBar.ShowHint := True;
  FSpeedTrackBar.Hint := 'Simulated days per real second';
  FSpeedTrackBar.OnChange := SpeedTrackBarChange;
  FTargetSimulationDaysPerSecond := FSpeedTrackBar.Position;

  FStatusBar := TStatusBar.Create(Self);
  FStatusBar.Parent := Self;
  FStatusBar.Align := alBottom;
  FStatusBar.SimplePanel := False;
  FStatusBar.Panels.Add;
  FStatusBar.Panels[0].Width := 180;
  FStatusBar.Panels.Add;
  FStatusBar.Panels[1].Width := 220;
  FStatusBar.Panels.Add;
  FStatusBar.Panels[2].Width := 140;
  FStatusBar.Panels[0].Text := 'Ready';
  FStatusBar.Panels[1].Text := 'Time: 0.00 days';
  FStatusBar.Panels[2].Text := 'Steps: 0';

  FMainContentPanel := TPanel.Create(Self);
  FMainContentPanel.Parent := Self;
  FMainContentPanel.Align := alClient;
  FMainContentPanel.BevelOuter := bvNone;

  FObjectPanel := TPanel.Create(Self);
  FObjectPanel.Parent := FMainContentPanel;
  FObjectPanel.Align := alLeft;
  FObjectPanel.Width := 260;
  FObjectPanel.BevelOuter := bvNone;
  FObjectPanel.Caption := '';

  FObjectTree := TTreeView.Create(Self);
  FObjectTree.Parent := FObjectPanel;
  FObjectTree.Align := alClient;
  FObjectTree.ReadOnly := True;
  FObjectTree.HideSelection := False;
  FObjectTree.ShowRoot := True;
  FObjectTree.OnChange := ObjectTreeChange;
  FObjectTree.OnMouseDown := ObjectTreeMouseDown;

  FObjectTreePopup := TPopupMenu.Create(Self);
  FObjectTreePopup.OnPopup := ObjectTreePopupPopup;
  FPropertiesMenuItem := TMenuItem.Create(FObjectTreePopup);
  FPropertiesMenuItem.Caption := 'Properties...';
  FPropertiesMenuItem.Enabled := False;
  FPropertiesMenuItem.OnClick := EditBodyPropertiesClick;
  FObjectTreePopup.Items.Add(FPropertiesMenuItem);
  FVisibilityMenuItem := TMenuItem.Create(FObjectTreePopup);
  FVisibilityMenuItem.Caption := 'Hide';
  FVisibilityMenuItem.OnClick := ObjectTreeShowHideClick;
  FObjectTreePopup.Items.Add(FVisibilityMenuItem);
  FDeleteMenuItem := TMenuItem.Create(FObjectTreePopup);
  FDeleteMenuItem.Caption := 'Delete';
  FDeleteMenuItem.Enabled := False;
  FObjectTreePopup.Items.Add(FDeleteMenuItem);
  FCenterViewMenuItem := TMenuItem.Create(FObjectTreePopup);
  FCenterViewMenuItem.Caption := 'Center visualization here';
  FCenterViewMenuItem.OnClick := ObjectTreeCenterViewClick;
  FObjectTreePopup.Items.Add(FCenterViewMenuItem);
  FCreateSatelliteMenuItem := TMenuItem.Create(FObjectTreePopup);
  FCreateSatelliteMenuItem.Caption := 'Create natural satellite...';
  FCreateSatelliteMenuItem.OnClick := WorkspaceCreateSatelliteClick;
  FObjectTreePopup.Items.Add(FCreateSatelliteMenuItem);
  { The popup is shown explicitly from ObjectTreeMouseDown. }
  FPopupBodyIndex := -1;
  FCreateSatelliteMode := False;
  FSatelliteParentIndex := -1;

  FWorkspaceSplitter := TSplitter.Create(Self);
  FWorkspaceSplitter.Parent := FMainContentPanel;
  FWorkspaceSplitter.Align := alLeft;
  FWorkspaceSplitter.Width := 5;
  FWorkspaceSplitter.MinSize := 160;
  FWorkspaceSplitter.ResizeStyle := rsUpdate;

  FView := TSystemView.Create(Self);
  FView.Parent := FMainContentPanel;
  FView.Align := alClient;
  FView.OnBodySelected := ViewBodySelected;
  FView.OnWorkspaceContextMenu := ViewContextMenuRequested;
  FView.OnWorkspaceClick := WorkspaceClicked;

  FWorkspacePopup := TPopupMenu.Create(Self);
  FWorkspacePopup.OnPopup := WorkspacePopupPopup;
  FWorkspacePropertiesMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspacePropertiesMenuItem.Caption := 'Properties...';
  FWorkspacePropertiesMenuItem.Enabled := False;
  FWorkspacePropertiesMenuItem.OnClick := EditBodyPropertiesClick;
  FWorkspacePopup.Items.Add(FWorkspacePropertiesMenuItem);
  FWorkspaceVisibilityMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspaceVisibilityMenuItem.Caption := 'Hide';
  FWorkspaceVisibilityMenuItem.OnClick := WorkspaceShowHideClick;
  FWorkspacePopup.Items.Add(FWorkspaceVisibilityMenuItem);
  FWorkspaceDeleteMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspaceDeleteMenuItem.Caption := 'Delete';
  FWorkspaceDeleteMenuItem.Enabled := False;
  FWorkspacePopup.Items.Add(FWorkspaceDeleteMenuItem);
  FWorkspaceCreateStarMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspaceCreateStarMenuItem.Caption := 'Create central star...';
  FWorkspaceCreateStarMenuItem.OnClick := WorkspaceCreateCentralStarClick;
  FWorkspacePopup.Items.Add(FWorkspaceCreateStarMenuItem);
  FWorkspaceCreatePlanetMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspaceCreatePlanetMenuItem.Caption := 'Create planet...';
  FWorkspaceCreatePlanetMenuItem.OnClick := WorkspaceCreatePlanetClick;
  FWorkspacePopup.Items.Add(FWorkspaceCreatePlanetMenuItem);
  FWorkspacePopup.Items.Add(NewLine);
  FWorkspaceResetViewMenuItem := TMenuItem.Create(FWorkspacePopup);
  FWorkspaceResetViewMenuItem.Caption := 'Reset view';
  FWorkspaceResetViewMenuItem.OnClick := WorkspaceResetViewClick;
  FWorkspacePopup.Items.Add(FWorkspaceResetViewMenuItem);
  FWorkspacePopupBodyIndex := -1;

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

  LoadTimeStepSettings(FRunTimeStepDays, FTimeStepDisplayUnit);
  LoadEncounterSettings(EncounterInfluenceThreshold,
    EncounterPredictionHorizonDays);
  FEncounterInfluenceThreshold := EncounterInfluenceThreshold;
  FEncounterPredictionHorizonDays := EncounterPredictionHorizonDays;
  LoadTrajectorySettings(TrajectoryHistoryDays, TrajectoryDistanceAU,
    AdaptiveTrajectoryRecording);
  FScenario := TScenario.Create;
  FEditorState := TScenarioInitialStateBuilder.Build(FScenario);
  InitialState := FEditorState;
  try
    FEngine := TSimulationEngine.Create(InitialState);
    FEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
    FEngine.EncounterPredictionHorizonDays :=
      FEncounterPredictionHorizonDays;
    FEngine.TrajectoryHistoryDays := TrajectoryHistoryDays;
    FEngine.TrajectoryDistanceAU := TrajectoryDistanceAU;
    FEngine.AdaptiveTrajectoryRecording := AdaptiveTrajectoryRecording;
    FEngine.PauseOnGravitationalEncounter :=
      FPauseOnEncounterCheckBox.Checked;
    FEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
    FView.UpdateState(InitialState, FEngine.GetTrajectoriesSnapshot,
      FEngine.TrajectoryHistoryDays);
    PopulateObjectTree;
    FDisplayedTimeDays := InitialState.TimeDays;
    FLastSpeedSampleTimeDays := InitialState.TimeDays;
    FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
    UpdateDiagnostics(InitialState, True);
    UpdateOrbitalElements(InitialState);
    FStartButton.Enabled := FScenario.CentralStarId <> 0;
    UpdateScenarioDocumentCaption;
  except
    FreeAndNil(FEditorState);
    raise;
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


procedure TForm1.ObjectTreeChange(Sender: TObject; Node: TTreeNode);
var
  LBodyIndex: Integer;
begin
  if FUpdatingObjectSelection or (Node = nil) or
     (Node.Parent = nil) or (Node.Data = nil) then
    Exit;

  LBodyIndex := NativeInt(Node.Data) - 1;
  FView.SelectBodyByIndex(LBodyIndex);
end;

procedure TForm1.ObjectTreeMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Node: TTreeNode;
  ScreenPoint: TPoint;
begin
  if Button <> mbRight then
    Exit;

  Node := FObjectTree.GetNodeAt(X, Y);
  if (Node = nil) or (Node.Parent = nil) or (Node.Data = nil) then
    Exit;

  FObjectTree.Selected := Node;
  ScreenPoint := FObjectTree.ClientToScreen(Point(X, Y));
  FObjectTreePopup.Popup(ScreenPoint.X, ScreenPoint.Y);
end;

procedure TForm1.ObjectTreePopupPopup(Sender: TObject);
var
  Node: TTreeNode;
  Snapshot: TSystemState;
  Trajectories: TTrajectorySnapshot;
begin
  FPopupBodyIndex := -1;
  FCreateSatelliteMenuItem.Enabled := False;
  FCenterViewMenuItem.Enabled := False;
  Node := FObjectTree.Selected;
  if (Node = nil) or (Node.Parent = nil) or (Node.Data = nil) then
  begin
    FPropertiesMenuItem.Enabled := False;
    FVisibilityMenuItem.Enabled := False;
    FDeleteMenuItem.Enabled := False;
    Exit;
  end;

  FPopupBodyIndex := NativeInt(Node.Data) - 1;
  FCenterViewMenuItem.Enabled := Assigned(FScenario) and
    (FPopupBodyIndex >= 0) and (FPopupBodyIndex < FScenario.BodyCount);
  FPropertiesMenuItem.Enabled := Assigned(FScenario) and
    (FPopupBodyIndex >= 0) and
    (FPopupBodyIndex < FScenario.BodyCount) and ScenarioMatchesEditorState;
  FDeleteMenuItem.Enabled := False;
  if Assigned(FScenario) and Assigned(FEngine) and
     (FEngine.Status = ssIdle) and
     (FPopupBodyIndex < FScenario.BodyCount) and
     (FScenario.Bodies[FPopupBodyIndex].Kind = bkPlanet) then
  begin
    FCreateSatelliteMenuItem.Enabled :=
      Assigned(FEditorState) and
      (FEditorState.BodyCount = FScenario.BodyCount);
  end;
  if FView.IsBodyVisible(FPopupBodyIndex) then
    FVisibilityMenuItem.Caption := 'Hide'
  else
    FVisibilityMenuItem.Caption := 'Show';
  FVisibilityMenuItem.Enabled := True;
end;

procedure TForm1.ObjectTreeShowHideClick(Sender: TObject);
begin
  if FPopupBodyIndex < 0 then
    Exit;
  FView.SetBodyVisible(FPopupBodyIndex,
    not FView.IsBodyVisible(FPopupBodyIndex));
end;

procedure TForm1.ObjectTreeCenterViewClick(Sender: TObject);
begin
  if not Assigned(FScenario) or
     (FPopupBodyIndex < 0) or
     (FPopupBodyIndex >= FScenario.BodyCount) then
    Exit;
  FView.SetReferenceBodyIndex(FPopupBodyIndex);
  SetStatusMessage('Visualization centered on ' +
    FScenario.Bodies[FPopupBodyIndex].Name);
end;

procedure TForm1.ViewContextMenuRequested(Sender: TObject; X, Y: Integer);
var
  BodyIndex: Integer;
  ScreenPoint: TPoint;
begin
  if FCreatePlanetMode or FCreateSatelliteMode then
  begin
    FCreatePlanetMode := False;
    FCreateSatelliteMode := False;
    FSatelliteParentIndex := -1;
    SetStatusMessage('Object placement cancelled');
    Exit;
  end;

  BodyIndex := FView.BodyIndexAt(X, Y);
  FWorkspacePopupBodyIndex := BodyIndex;
  if BodyIndex >= 0 then
  begin
    FView.SelectBodyByIndex(BodyIndex);
    ViewBodySelected(FView, BodyIndex);
  end;

  ScreenPoint := FView.ClientToScreen(Point(X, Y));
  FWorkspacePopup.Popup(ScreenPoint.X, ScreenPoint.Y);
end;

procedure TForm1.WorkspacePopupPopup(Sender: TObject);
begin
  FWorkspaceCreateStarMenuItem.Enabled := False;
  FWorkspaceCreatePlanetMenuItem.Enabled := False;
  if (FWorkspacePopupBodyIndex < 0) and Assigned(FScenario) and
     Assigned(FEngine) and (FEngine.Status = ssIdle) and
     (FScenario.CentralStarId = 0) then
  begin
    FWorkspaceCreateStarMenuItem.Enabled :=
      Assigned(FEditorState) and (FEditorState.BodyCount = 0);
  end;

  if (FWorkspacePopupBodyIndex < 0) and Assigned(FScenario) and
     Assigned(FEngine) and (FEngine.Status = ssIdle) and
     (FScenario.CentralStarId <> 0) then
  begin
    FWorkspaceCreatePlanetMenuItem.Enabled :=
      Assigned(FEditorState) and
      (FEditorState.BodyCount = FScenario.BodyCount);
  end;

  FWorkspacePropertiesMenuItem.Enabled := Assigned(FScenario) and
    (FWorkspacePopupBodyIndex >= 0) and
    (FWorkspacePopupBodyIndex < FScenario.BodyCount) and
    ScenarioMatchesEditorState;
  FWorkspaceDeleteMenuItem.Enabled := False;
  FWorkspaceVisibilityMenuItem.Enabled := FWorkspacePopupBodyIndex >= 0;
  if FWorkspacePopupBodyIndex >= 0 then
  begin
    if FView.IsBodyVisible(FWorkspacePopupBodyIndex) then
      FWorkspaceVisibilityMenuItem.Caption := 'Hide'
    else
      FWorkspaceVisibilityMenuItem.Caption := 'Show';
  end;
  FWorkspaceResetViewMenuItem.Enabled := True;
end;

function TForm1.ScenarioMatchesEditorState: Boolean;
var
  I: Integer;
begin
  Result := False;
  if not Assigned(FScenario) or not Assigned(FEditorState) then
    Exit;

  if FEditorState.BodyCount <> FScenario.BodyCount then
    Exit;
  for I := 0 to FScenario.BodyCount - 1 do
    if FEditorState.BodyInfo[I].Id <> FScenario.Bodies[I].Id then
      Exit;
  Result := True;
end;

procedure TForm1.RebuildEngineFromScenario;
var
  InitialState: TSystemState;
  Trajectories: TTrajectorySnapshot;
  NewEngine: TSimulationEngine;
begin
  InitialState := TScenarioInitialStateBuilder.Build(FScenario);
  try
    NewEngine := TSimulationEngine.Create(InitialState);
    try
      NewEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
      NewEngine.EncounterPredictionHorizonDays :=
        FEncounterPredictionHorizonDays;
      NewEngine.TrajectoryHistoryDays := FEngine.TrajectoryHistoryDays;
      NewEngine.TrajectoryDistanceAU := FEngine.TrajectoryDistanceAU;
      NewEngine.AdaptiveTrajectoryRecording :=
        FEngine.AdaptiveTrajectoryRecording;
      NewEngine.PauseOnGravitationalEncounter :=
        FPauseOnEncounterCheckBox.Checked;
      NewEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
      NewEngine.TargetSimulationDaysPerSecond :=
        FTargetSimulationDaysPerSecond;
    except
      NewEngine.Free;
      raise;
    end;

    FRefreshTimer.Enabled := False;
    FreeAndNil(FEngine);
    FEngine := NewEngine;

    FreeAndNil(FEditorState);
    FEditorState := InitialState;
    InitialState := nil;
    Trajectories := FEngine.GetTrajectoriesSnapshot;
    FView.UpdateState(FEditorState, Trajectories,
      FEngine.TrajectoryHistoryDays);
    FDisplayedTimeDays := FEditorState.TimeDays;
    FLastSpeedSampleTimeDays := FEditorState.TimeDays;
    FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
    UpdateDiagnostics(FEditorState, True);
    UpdateOrbitalElements(FEditorState);

    PopulateObjectTree;
    FStartButton.Enabled := FScenario.CentralStarId <> 0;
    FPauseButton.Enabled := False;
    FStopButton.Enabled := False;
    FPauseButton.Caption := 'Pause';
    FEventsDirty := True;
    FLastEventSequence := 0;
    RefreshEventJournal;
    UpdateSpeedLabel;
    UpdateStatus;
  finally
    InitialState.Free;
  end;
end;

procedure TForm1.WorkspaceCreateCentralStarClick(Sender: TObject);
var
  Values: array[0..2] of string;
  FormatSettings: TFormatSettings;
  MassSolar, PhysicalRadiusAU: Double;
begin
  if not Assigned(FScenario) or not Assigned(FEngine) or
     (FEngine.Status <> ssIdle) or (FScenario.CentralStarId <> 0) then
    Exit;

  Values[0] := 'Sun';
  Values[1] := '1.0';
  Values[2] := '0.00465047';
  if not InputQuery('Create central star',
    ['Name', 'Mass (solar masses)', 'Physical radius (AU)'], Values) then
    Exit;

  FormatSettings := TFormatSettings.Invariant;
  if not TryStrToFloat(Trim(Values[1]), MassSolar, FormatSettings) or
     not TryStrToFloat(Trim(Values[2]), PhysicalRadiusAU, FormatSettings) then
  begin
    MessageDlg('Mass and physical radius must be valid numbers. Use a dot as the decimal separator.',
      mtError, [mbOK], 0);
    Exit;
  end;

  try
    FScenario.AddCentralStar(Trim(Values[0]), MassSolar, PhysicalRadiusAU);
    RebuildEngineFromScenario;
    MarkScenarioModified;
    SetStatusMessage('Central star created');
  except
    on E: Exception do
      MessageDlg('The central star could not be created.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
end;

procedure TForm1.WorkspaceCreatePlanetClick(Sender: TObject);
begin
  if not Assigned(FScenario) or not Assigned(FEngine) or
     (FEngine.Status <> ssIdle) or (FScenario.CentralStarId = 0) then
    Exit;
  FCreatePlanetMode := True;
  SetStatusMessage('Click the workspace to set the initial position; right-click to cancel');
end;

procedure TForm1.WorkspaceClicked(Sender: TObject; AWorldX, AWorldY: Double);
begin
  if FCreateSatelliteMode then
  begin
    FCreateSatelliteMode := False;
    CreateSatelliteAt(AWorldX, AWorldY);
    Exit;
  end;
  if not FCreatePlanetMode then
    Exit;
  FCreatePlanetMode := False;
  CreatePlanetAt(AWorldX, AWorldY);
end;

procedure TForm1.CreatePlanetAt(const AWorldX, AWorldY: Double);
var
  Values: array[0..6] of string;
  Prompts: array[0..6] of string;
  FS: TFormatSettings;
  MassSolar, PhysicalRadiusAU, InitialDistanceAU, SemiMajorAxisAU,
    Eccentricity: Double;
  InclinationDeg, ArgumentPeriapsisDeg, TrueAnomalyRad: Double;
  StarX, StarY, ClickDistanceAU, DeltaX, DeltaY: Double;
  Snapshot: TSystemState;
  I: Integer;
  Candidate, PreviousScenario: TScenario;
  Body: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
  ErrorText: string;
begin
  if not Assigned(FScenario) or not Assigned(FEngine) or
     (FEngine.Status <> ssIdle) or (FScenario.CentralStarId = 0) then
    Exit;

  Snapshot := FEditorState;
  if not Assigned(Snapshot) or
     (Snapshot.BodyCount <> FScenario.BodyCount) then
    Exit;
  I := -1;
  for I := 0 to Snapshot.BodyCount - 1 do
    if Snapshot.BodyInfo[I].Id = FScenario.CentralStarId then
      Break;
  if (I < 0) or (I >= Snapshot.BodyCount) then
    Exit;
  StarX := Snapshot.PositionXAU[I];
  StarY := Snapshot.PositionYAU[I];

  DeltaX := AWorldX - StarX;
  DeltaY := AWorldY - StarY;
  ClickDistanceAU := Sqrt(Sqr(DeltaX) + Sqr(DeltaY));
  if (ClickDistanceAU <= 0.0) or IsNan(ClickDistanceAU) or
     IsInfinite(ClickDistanceAU) then
  begin
    SetStatusMessage('Planet placement cancelled: click farther from the star');
    Exit;
  end;
  FS := TFormatSettings.Invariant;
  Values[0] := 'Earth';
  Values[1] := '0.000003003';
  Values[2] := '0.0000426';
  Values[3] := FloatToStr(ClickDistanceAU, FS);
  Values[4] := '0.0167';
  Values[5] := '0.0';
  Values[6] := '0.0';
  Prompts[0] := 'Name';
  Prompts[1] := 'Mass (solar masses)';
  Prompts[2] := 'Physical radius (AU)';
  Prompts[3] := 'Initial distance from star (AU)';
  Prompts[4] := 'Eccentricity (0 to less than 1)';
  Prompts[5] := 'Inclination (degrees)';
  Prompts[6] := 'Argument of periapsis (degrees)';
  if not InputQuery('Create planet', Prompts, Values) then
    Exit;

  if not TryStrToFloat(Trim(Values[1]), MassSolar, FS) or
     not TryStrToFloat(Trim(Values[2]), PhysicalRadiusAU, FS) or
     not TryStrToFloat(Trim(Values[3]), InitialDistanceAU, FS) or
     not TryStrToFloat(Trim(Values[4]), Eccentricity, FS) or
     not TryStrToFloat(Trim(Values[5]), InclinationDeg, FS) or
     not TryStrToFloat(Trim(Values[6]), ArgumentPeriapsisDeg, FS) or
     IsNan(MassSolar) or IsInfinite(MassSolar) or
     IsNan(PhysicalRadiusAU) or IsInfinite(PhysicalRadiusAU) or
     IsNan(InitialDistanceAU) or IsInfinite(InitialDistanceAU) or
     IsNan(Eccentricity) or IsInfinite(Eccentricity) or
     IsNan(InclinationDeg) or IsInfinite(InclinationDeg) or
     IsNan(ArgumentPeriapsisDeg) or IsInfinite(ArgumentPeriapsisDeg) or
     (MassSolar <= 0.0) or (PhysicalRadiusAU <= 0.0) or
     (InitialDistanceAU <= 0.0) or (Eccentricity < 0.0) or
     (Eccentricity >= 1.0) or (InclinationDeg < 0.0) or
     (InclinationDeg > 180.0) then
  begin
    MessageDlg('Enter valid finite values. Mass, physical radius and initial distance must be positive; eccentricity must be in [0, 1); inclination must be in [0, 180]. Use a dot as the decimal separator.',
      mtError, [mbOK], 0);
    Exit;
  end;

  TrueAnomalyRad := ArcTan2(DeltaY, DeltaX) -
    DegToRad(ArgumentPeriapsisDeg);
  SemiMajorAxisAU := InitialDistanceAU *
    (1.0 + Eccentricity * Cos(TrueAnomalyRad)) /
    (1.0 - Sqr(Eccentricity));
  if IsNan(SemiMajorAxisAU) or IsInfinite(SemiMajorAxisAU) or
     (SemiMajorAxisAU <= 0.0) then
  begin
    MessageDlg('The selected initial distance and eccentricity do not define a valid elliptic orbit.',
      mtError, [mbOK], 0);
    Exit;
  end;

  Candidate := TScenario.FromJSON(FScenario.ToJSON);
  try
    Body := Candidate.AddBody(Trim(Values[0]), bkPlanet, MassSolar,
      PhysicalRadiusAU);
    Orbit := Body.Orbit;
    Orbit.Mode := somKeplerianElements;
    Orbit.SizeMode := osmSemiMajorAxis;
    Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
    Orbit.Eccentricity := Eccentricity;
    Orbit.InclinationRad := DegToRad(InclinationDeg);
    Orbit.ArgumentPeriapsisRad := DegToRad(ArgumentPeriapsisDeg);
    Orbit.TrueAnomalyRad := TrueAnomalyRad;
    Body.Orbit := Orbit;

    if not Candidate.Validate(ErrorText) then
      raise EArgumentException.Create(ErrorText);

    PreviousScenario := FScenario;
    FScenario := Candidate;
    try
      RebuildEngineFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      MarkScenarioModified;
      SetStatusMessage('Planet created');
    except
      FScenario := PreviousScenario;
      raise;
    end;
  except
    on E: Exception do
      MessageDlg('The planet could not be created.' + sLineBreak + E.Message,
        mtError, [mbOK], 0);
  end;
  Candidate.Free;
end;

procedure TForm1.WorkspaceCreateSatelliteClick(Sender: TObject);
var
  Node: TTreeNode;
begin
  if not Assigned(FScenario) or not Assigned(FEngine) or
     (FEngine.Status <> ssIdle) then
    Exit;
  Node := FObjectTree.Selected;
  if (Node = nil) or (Node.Data = nil) then
    Exit;
  FSatelliteParentIndex := NativeInt(Node.Data) - 1;
  if (FSatelliteParentIndex < 0) or
     (FSatelliteParentIndex >= FScenario.BodyCount) or
     (FScenario.Bodies[FSatelliteParentIndex].Kind <> bkPlanet) then
    Exit;
  FCreateSatelliteMode := True;
  SetStatusMessage('Click the workspace to set the satellite initial position; right-click to cancel');
end;

procedure TForm1.EditBodyPropertiesClick(Sender: TObject);
var
  BodyIndex: Integer;
  BodyId: TBodyId;
  Values: array[0..16] of string;
  Prompts: array[0..16] of string;
  BasicValues: array[0..2] of string;
  BasicPrompts: array[0..2] of string;
  FS: TFormatSettings;
  MassSolar, PhysicalRadiusAU: Double;
  ModeValue, SizeModeValue, ProgradeValue: Integer;
  SemiMajorAxisAU, PeriodDays, PeriapsisAU, ApoapsisAU: Double;
  Eccentricity, InclinationDeg, ArgumentPeriapsisDeg,
    TrueAnomalyDeg, InitialRadiusAU, InitialSpeedAUPerDay,
    DirectionAngleDeg: Double;
  Candidate, PreviousScenario: TScenario;
  Body: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
  ErrorText: string;
  IsStar: Boolean;
begin
  if not ScenarioMatchesEditorState then
    Exit;

  if Sender = FPropertiesMenuItem then
    BodyIndex := FPopupBodyIndex
  else
    BodyIndex := FWorkspacePopupBodyIndex;

  if (BodyIndex < 0) or (BodyIndex >= FScenario.BodyCount) then
    Exit;

  BodyId := FScenario.Bodies[BodyIndex].Id;
  IsStar := FScenario.Bodies[BodyIndex].Kind = bkStar;
  FS := TFormatSettings.Invariant;

  if IsStar then
  begin
    BasicValues[0] := FScenario.Bodies[BodyIndex].Name;
    BasicValues[1] := FloatToStr(FScenario.Bodies[BodyIndex].MassSolar, FS);
    BasicValues[2] := FloatToStr(
      FScenario.Bodies[BodyIndex].PhysicalRadiusAU, FS);
    BasicPrompts[0] := 'Name';
    BasicPrompts[1] := 'Mass (solar masses)';
    BasicPrompts[2] := 'Physical radius (AU)';
    if not InputQuery('Central star properties', BasicPrompts,
      BasicValues) then
      Exit;

    if (Trim(BasicValues[0]) = '') or
       not TryStrToFloat(Trim(BasicValues[1]), MassSolar, FS) or
       not TryStrToFloat(Trim(BasicValues[2]), PhysicalRadiusAU, FS) or
       IsNan(MassSolar) or IsInfinite(MassSolar) or
       IsNan(PhysicalRadiusAU) or IsInfinite(PhysicalRadiusAU) or
       (MassSolar <= 0.0) or (PhysicalRadiusAU <= 0.0) then
    begin
      MessageDlg('Enter a non-empty name and positive finite mass and physical radius. Use a dot as the decimal separator.',
        mtError, [mbOK], 0);
      Exit;
    end;
  end
  else
  begin
    Body := FScenario.Bodies[BodyIndex];
    Orbit := Body.Orbit;
    Values[0] := Body.Name;
    Values[1] := FloatToStr(Body.MassSolar, FS);
    Values[2] := FloatToStr(Body.PhysicalRadiusAU, FS);
    if Orbit.Mode = somKeplerianElements then
      ModeValue := 0
    else
      ModeValue := 1;
    Values[3] := IntToStr(ModeValue);
    Values[4] := IntToStr(Ord(Orbit.SizeMode));
    Values[5] := FloatToStr(Orbit.SemiMajorAxisAU, FS);
    Values[6] := FloatToStr(Orbit.PeriodDays, FS);
    Values[7] := FloatToStr(Orbit.PeriapsisAU, FS);
    Values[8] := FloatToStr(Orbit.ApoapsisAU, FS);
    Values[9] := FloatToStr(Orbit.Eccentricity, FS);
    Values[10] := FloatToStr(RadToDeg(Orbit.InclinationRad), FS);
    Values[11] := FloatToStr(RadToDeg(Orbit.ArgumentPeriapsisRad), FS);
    Values[12] := FloatToStr(RadToDeg(Orbit.TrueAnomalyRad), FS);
    Values[13] := FloatToStr(Orbit.InitialRadiusAU, FS);
    Values[14] := FloatToStr(Orbit.InitialSpeedAUPerDay, FS);
    Values[15] := FloatToStr(Orbit.DirectionAngleDeg, FS);
    if Orbit.Prograde then
      Values[16] := '1'
    else
      Values[16] := '0';

    Prompts[0] := 'Name';
    Prompts[1] := 'Mass (solar masses)';
    Prompts[2] := 'Physical radius (AU)';
    Prompts[3] := 'Orbit mode (0=Keplerian, 1=initial velocity)';
    Prompts[4] := 'Size mode (0=a, 1=period, 2=periapsis, 3=apoapsis, 4=both)';
    Prompts[5] := 'Semi-major axis (AU; negative for hyperbolic)';
    Prompts[6] := 'Orbital period (days; elliptic only)';
    Prompts[7] := 'Periapsis distance (AU)';
    Prompts[8] := 'Apoapsis distance (AU; elliptic only)';
    Prompts[9] := 'Eccentricity (e >= 0; e <> 1 for semi-major axis)';
    Prompts[10] := 'Inclination (degrees, 0..180)';
    Prompts[11] := 'Argument of periapsis (degrees)';
    Prompts[12] := 'True anomaly (degrees)';
    Prompts[13] := 'Initial radius from parent (AU)';
    Prompts[14] := 'Initial speed (AU/day)';
    Prompts[15] := 'Direction angle (degrees: 0 outward, 90 tangential, 180 inward)';
    Prompts[16] := 'Prograde (1) / retrograde (0)';
    if not InputQuery('Object properties and orbit', Prompts, Values) then
      Exit;

    if (Trim(Values[0]) = '') or
       not TryStrToFloat(Trim(Values[1]), MassSolar, FS) or
       not TryStrToFloat(Trim(Values[2]), PhysicalRadiusAU, FS) or
       IsNan(MassSolar) or IsInfinite(MassSolar) or
       IsNan(PhysicalRadiusAU) or IsInfinite(PhysicalRadiusAU) or
       (MassSolar <= 0.0) or (PhysicalRadiusAU <= 0.0) then
    begin
      MessageDlg('Enter a non-empty name and positive finite mass and physical radius. Use a dot as the decimal separator.',
        mtError, [mbOK], 0);
      Exit;
    end;

    if not TryStrToInt(Trim(Values[3]), ModeValue) or
       not (ModeValue in [0, 1]) or
       not TryStrToInt(Trim(Values[4]), SizeModeValue) or
       (SizeModeValue < Ord(Low(TScenarioOrbitSizeMode))) or
       (SizeModeValue > Ord(High(TScenarioOrbitSizeMode))) or
       not TryStrToFloat(Trim(Values[10]), InclinationDeg, FS) or
       not TryStrToFloat(Trim(Values[11]), ArgumentPeriapsisDeg, FS) or
       not TryStrToFloat(Trim(Values[12]), TrueAnomalyDeg, FS) or
       IsNan(InclinationDeg) or IsInfinite(InclinationDeg) or
       IsNan(ArgumentPeriapsisDeg) or IsInfinite(ArgumentPeriapsisDeg) or
       IsNan(TrueAnomalyDeg) or IsInfinite(TrueAnomalyDeg) or
       (InclinationDeg < 0.0) or (InclinationDeg > 180.0) then
    begin
      MessageDlg('Invalid orbit mode, size mode, or angular value. Use finite numbers and a dot as the decimal separator.',
        mtError, [mbOK], 0);
      Exit;
    end;

    Orbit := Body.Orbit;
    Orbit.Mode := TScenarioOrbitMode(ModeValue);
    Orbit.InclinationRad := DegToRad(InclinationDeg);
    Orbit.ArgumentPeriapsisRad := DegToRad(ArgumentPeriapsisDeg);
    Orbit.TrueAnomalyRad := DegToRad(TrueAnomalyDeg);

    if Orbit.Mode = somKeplerianElements then
    begin
      Orbit.SizeMode := TScenarioOrbitSizeMode(SizeModeValue);
      if not TryStrToFloat(Trim(Values[9]), Eccentricity, FS) or
         IsNan(Eccentricity) or IsInfinite(Eccentricity) or
         (Eccentricity < 0.0) then
      begin
        MessageDlg('Eccentricity must be a finite non-negative number.',
          mtError, [mbOK], 0);
        Exit;
      end;
      Orbit.Eccentricity := Eccentricity;

      case Orbit.SizeMode of
        osmSemiMajorAxis:
          if not TryStrToFloat(Trim(Values[5]), SemiMajorAxisAU, FS) or
             IsNan(SemiMajorAxisAU) or IsInfinite(SemiMajorAxisAU) then
          begin
            MessageDlg('Enter a finite semi-major axis.', mtError, [mbOK], 0);
            Exit;
          end
          else
            Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
        osmPeriod:
          if not TryStrToFloat(Trim(Values[6]), PeriodDays, FS) or
             IsNan(PeriodDays) or IsInfinite(PeriodDays) then
          begin
            MessageDlg('Enter a finite orbital period.', mtError, [mbOK], 0);
            Exit;
          end
          else
            Orbit.PeriodDays := PeriodDays;
        osmPeriapsis:
          if not TryStrToFloat(Trim(Values[7]), PeriapsisAU, FS) or
             IsNan(PeriapsisAU) or IsInfinite(PeriapsisAU) then
          begin
            MessageDlg('Enter a finite periapsis distance.', mtError, [mbOK], 0);
            Exit;
          end
          else
            Orbit.PeriapsisAU := PeriapsisAU;
        osmApoapsis:
          if not TryStrToFloat(Trim(Values[8]), ApoapsisAU, FS) or
             IsNan(ApoapsisAU) or IsInfinite(ApoapsisAU) then
          begin
            MessageDlg('Enter a finite apoapsis distance.', mtError, [mbOK], 0);
            Exit;
          end
          else
            Orbit.ApoapsisAU := ApoapsisAU;
        osmPeriapsisAndApoapsis:
          begin
            if not TryStrToFloat(Trim(Values[7]), PeriapsisAU, FS) or
               not TryStrToFloat(Trim(Values[8]), ApoapsisAU, FS) or
               IsNan(PeriapsisAU) or IsInfinite(PeriapsisAU) or
               IsNan(ApoapsisAU) or IsInfinite(ApoapsisAU) or
               (PeriapsisAU <= 0.0) or (ApoapsisAU <= PeriapsisAU) then
            begin
              MessageDlg('Apoapsis must be greater than a positive periapsis distance.',
                mtError, [mbOK], 0);
              Exit;
            end;
            Orbit.PeriapsisAU := PeriapsisAU;
            Orbit.ApoapsisAU := ApoapsisAU;
            Orbit.Eccentricity :=
              (ApoapsisAU - PeriapsisAU) / (ApoapsisAU + PeriapsisAU);
          end;
      end;
    end
    else
    begin
      if not TryStrToFloat(Trim(Values[13]), InitialRadiusAU, FS) or
         not TryStrToFloat(Trim(Values[14]), InitialSpeedAUPerDay, FS) or
         not TryStrToFloat(Trim(Values[15]), DirectionAngleDeg, FS) or
         not TryStrToInt(Trim(Values[16]), ProgradeValue) or
         IsNan(InitialRadiusAU) or IsInfinite(InitialRadiusAU) or
         IsNan(InitialSpeedAUPerDay) or IsInfinite(InitialSpeedAUPerDay) or
         IsNan(DirectionAngleDeg) or IsInfinite(DirectionAngleDeg) or
         not (ProgradeValue in [0, 1]) then
      begin
        MessageDlg('Enter finite radius, speed and direction values, and set prograde to 1 or retrograde to 0.',
          mtError, [mbOK], 0);
        Exit;
      end;
      Orbit.InitialRadiusAU := InitialRadiusAU;
      Orbit.InitialSpeedAUPerDay := InitialSpeedAUPerDay;
      Orbit.DirectionAngleDeg := DirectionAngleDeg;
      Orbit.Prograde := ProgradeValue = 1;
    end;
  end;

  Candidate := TScenario.FromJSON(FScenario.ToJSON);
  try
    Body := Candidate.FindBody(BodyId);
    if Body = nil then
      raise EInvalidOperation.Create('The selected object no longer exists.');
    if IsStar then
    begin
      Body.Name := Trim(BasicValues[0]);
      Body.MassSolar := MassSolar;
      Body.PhysicalRadiusAU := PhysicalRadiusAU;
    end
    else
    begin
      Body.Name := Trim(Values[0]);
      Body.MassSolar := MassSolar;
      Body.PhysicalRadiusAU := PhysicalRadiusAU;
      Body.Orbit := Orbit;
    end;

    if not Candidate.Validate(ErrorText) then
      raise EArgumentException.Create(ErrorText);

    PreviousScenario := FScenario;
    FScenario := Candidate;
    try
      RebuildEngineFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      MarkScenarioModified;
      SetStatusMessage('Object properties updated');
    except
      FScenario := PreviousScenario;
      raise;
    end;
  except
    on E: Exception do
      MessageDlg('Object properties could not be updated.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
  Candidate.Free;
end;

procedure TForm1.CreateSatelliteAt(const AWorldX, AWorldY: Double);
var
  Values: array[0..6] of string;
  Prompts: array[0..6] of string;
  FS: TFormatSettings;
  MassSolar, PhysicalRadiusAU, InitialDistanceAU, SemiMajorAxisAU,
    Eccentricity: Double;
  InclinationDeg, ArgumentPeriapsisDeg, TrueAnomalyRad: Double;
  ParentX, ParentY, ClickDistanceAU, DeltaX, DeltaY: Double;
  ParentPeriapsisAU, ParentMassSolar, CentralStarMassSolar: Double;
  HillRadiusAU, SatelliteApoapsisAU: Double;
  CentralStarIndex, I: Integer;
  ParentElements: TOrbitalElements;
  Snapshot: TSystemState;
  Candidate, PreviousScenario: TScenario;
  Body: TScenarioBody;
  Orbit: TScenarioOrbitDefinition;
  ErrorText: string;
begin
  if not Assigned(FScenario) or not Assigned(FEngine) or
     (FEngine.Status <> ssIdle) or
     (FSatelliteParentIndex < 0) or
     (FSatelliteParentIndex >= FScenario.BodyCount) then
    Exit;

  Snapshot := FEditorState;
  if not Assigned(Snapshot) or
     (Snapshot.BodyCount <> FScenario.BodyCount) then
    Exit;
  ParentX := Snapshot.PositionXAU[FSatelliteParentIndex];
  ParentY := Snapshot.PositionYAU[FSatelliteParentIndex];

  CentralStarIndex := -1;
  for I := 0 to FScenario.BodyCount - 1 do
    if FScenario.Bodies[I].Kind = bkStar then
    begin
      CentralStarIndex := I;
      Break;
    end;
  ParentPeriapsisAU := 0.0;
  ParentMassSolar := Snapshot.MassSolar[FSatelliteParentIndex];
  CentralStarMassSolar := 0.0;
  if CentralStarIndex >= 0 then
  begin
    CentralStarMassSolar := Snapshot.MassSolar[CentralStarIndex];
    ParentElements := TOrbitalElementsCalculator.Calculate(
      Snapshot, CentralStarIndex, FSatelliteParentIndex);
    if (ParentElements.Regime = ortElliptic) and
       ParentElements.HasSemiMajorAxis then
      ParentPeriapsisAU := ParentElements.PeriapsisDistanceAU;
  end;

  DeltaX := AWorldX - ParentX;
  DeltaY := AWorldY - ParentY;
  ClickDistanceAU := Sqrt(Sqr(DeltaX) + Sqr(DeltaY));
  if (ClickDistanceAU <= 0.0) or IsNan(ClickDistanceAU) or
     IsInfinite(ClickDistanceAU) then
  begin
    SetStatusMessage('Satellite placement cancelled: click farther from the planet');
    Exit;
  end;

  FS := TFormatSettings.Invariant;
  Values[0] := 'Moon';
  Values[1] := '0.00000003694';
  Values[2] := '0.000011614';
  Values[3] := FloatToStr(ClickDistanceAU, FS);
  Values[4] := '0.0549';
  Values[5] := '5.145';
  Values[6] := '0.0';
  Prompts[0] := 'Name';
  Prompts[1] := 'Mass (solar masses)';
  Prompts[2] := 'Physical radius (AU)';
  Prompts[3] := 'Initial distance from planet (AU)';
  Prompts[4] := 'Eccentricity (0 to less than 1)';
  Prompts[5] := 'Inclination (degrees)';
  Prompts[6] := 'Argument of periapsis (degrees)';
  if not InputQuery('Create natural satellite', Prompts, Values) then
    Exit;

  if not TryStrToFloat(Trim(Values[1]), MassSolar, FS) or
     not TryStrToFloat(Trim(Values[2]), PhysicalRadiusAU, FS) or
     not TryStrToFloat(Trim(Values[3]), InitialDistanceAU, FS) or
     not TryStrToFloat(Trim(Values[4]), Eccentricity, FS) or
     not TryStrToFloat(Trim(Values[5]), InclinationDeg, FS) or
     not TryStrToFloat(Trim(Values[6]), ArgumentPeriapsisDeg, FS) or
     IsNan(MassSolar) or IsInfinite(MassSolar) or
     IsNan(PhysicalRadiusAU) or IsInfinite(PhysicalRadiusAU) or
     IsNan(InitialDistanceAU) or IsInfinite(InitialDistanceAU) or
     IsNan(Eccentricity) or IsInfinite(Eccentricity) or
     IsNan(InclinationDeg) or IsInfinite(InclinationDeg) or
     IsNan(ArgumentPeriapsisDeg) or IsInfinite(ArgumentPeriapsisDeg) or
     (MassSolar <= 0.0) or (PhysicalRadiusAU <= 0.0) or
     (InitialDistanceAU <= 0.0) or (Eccentricity < 0.0) or
     (Eccentricity >= 1.0) or (InclinationDeg < 0.0) or
     (InclinationDeg > 180.0) then
  begin
    MessageDlg('Enter valid finite values. Mass, physical radius and initial distance must be positive; eccentricity must be in [0, 1); inclination must be in [0, 180]. Use a dot as the decimal separator.',
      mtError, [mbOK], 0);
    Exit;
  end;

  TrueAnomalyRad := ArcTan2(DeltaY, DeltaX) -
    DegToRad(ArgumentPeriapsisDeg);
  SemiMajorAxisAU := InitialDistanceAU *
    (1.0 + Eccentricity * Cos(TrueAnomalyRad)) /
    (1.0 - Sqr(Eccentricity));
  if IsNan(SemiMajorAxisAU) or IsInfinite(SemiMajorAxisAU) or
     (SemiMajorAxisAU <= 0.0) then
  begin
    MessageDlg('The selected initial distance and eccentricity do not define a valid elliptic orbit.',
      mtError, [mbOK], 0);
    Exit;
  end;

  // A two-body satellite orbit can still be unstable in the full
  // star-planet-satellite system when it approaches the planet's Hill limit.
  // Use the planet's osculating periapsis for a conservative Hill estimate.
  if (ParentPeriapsisAU > 0.0) and
     (ParentMassSolar > 0.0) and (CentralStarMassSolar > 0.0) then
  begin
    HillRadiusAU := ParentPeriapsisAU *
      Power(ParentMassSolar / (3.0 * CentralStarMassSolar), 1.0 / 3.0);
    SatelliteApoapsisAU := SemiMajorAxisAU * (1.0 + Eccentricity);
    if not IsNan(HillRadiusAU) and not IsInfinite(HillRadiusAU) and
       (HillRadiusAU > 0.0) and
       (SatelliteApoapsisAU > 0.5 * HillRadiusAU) then
      if MessageDlg(Format(
        'The satellite apoapsis (%.6g AU) exceeds half the estimated Hill radius of the parent planet (%.6g AU). ' +
        'The orbit may be unstable under the star''s perturbations. Create it anyway?',
        [SatelliteApoapsisAU, HillRadiusAU]),
        mtWarning, [mbYes, mbNo], 0) <> mrYes then
        Exit;
  end;

  Candidate := TScenario.FromJSON(FScenario.ToJSON);
  try
    Body := Candidate.AddSatellite(
      FScenario.Bodies[FSatelliteParentIndex].Id, Trim(Values[0]),
      MassSolar, PhysicalRadiusAU);
    Orbit := Body.Orbit;
    Orbit.Mode := somKeplerianElements;
    Orbit.SizeMode := osmSemiMajorAxis;
    Orbit.SemiMajorAxisAU := SemiMajorAxisAU;
    Orbit.Eccentricity := Eccentricity;
    Orbit.InclinationRad := DegToRad(InclinationDeg);
    Orbit.ArgumentPeriapsisRad := DegToRad(ArgumentPeriapsisDeg);
    Orbit.TrueAnomalyRad := TrueAnomalyRad;
    Body.Orbit := Orbit;

    if not Candidate.Validate(ErrorText) then
      raise EArgumentException.Create(ErrorText);

    PreviousScenario := FScenario;
    FScenario := Candidate;
    try
      RebuildEngineFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      FSatelliteParentIndex := -1;
      MarkScenarioModified;
      SetStatusMessage('Natural satellite created');
    except
      FScenario := PreviousScenario;
      raise;
    end;
  except
    on E: Exception do
      MessageDlg('The natural satellite could not be created.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
  Candidate.Free;
end;

procedure TForm1.WorkspaceShowHideClick(Sender: TObject);
begin
  if FWorkspacePopupBodyIndex < 0 then
    Exit;
  FView.SetBodyVisible(FWorkspacePopupBodyIndex,
    not FView.IsBodyVisible(FWorkspacePopupBodyIndex));
end;

procedure TForm1.WorkspaceResetViewClick(Sender: TObject);
begin
  FView.ResetCamera;
end;

procedure TForm1.ViewBodySelected(Sender: TObject; ABodyIndex: Integer);
var
  Node: TTreeNode;
begin
  if not Assigned(FObjectTree) then
    Exit;

  FUpdatingObjectSelection := True;
  try
    Node := FObjectTree.Items.GetFirstNode;
    while Node <> nil do
    begin
      if (Node.Data <> nil) and
         ((NativeInt(Node.Data) - 1) = ABodyIndex) then
      begin
        FObjectTree.Selected := Node;
        Exit;
      end;
      Node := Node.GetNext;
    end;
  finally
    FUpdatingObjectSelection := False;
  end;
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
    FActualSimulationDaysPerSecond := 0.0;
    FLastSpeedSampleTimeDays := FDisplayedTimeDays;
    FLastSpeedSampleTicks := TStopwatch.GetTimeStamp;
    UpdateSpeedLabel;
    FEngine.Start(FRunTimeStepDays);

    FStartButton.Enabled := False;
    FPauseButton.Enabled := True;
    FStopButton.Enabled := True;
    FRefreshTimer.Enabled := True;
    UpdateStatus;
  except
    on E: Exception do
    begin
      SetStatusMessage('Start failed: ' + E.Message);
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


procedure TForm1.UpdateScenarioDocumentCaption;
var
  DocumentName, DirtyMark: string;
begin
  if FScenarioFileName = '' then
    DocumentName := 'Untitled'
  else
    DocumentName := ExtractFileName(FScenarioFileName);
  if FScenarioModified then
    DirtyMark := '*'
  else
    DirtyMark := '';
  Caption := 'Planetary System Simulator - ' + DocumentName + DirtyMark;
end;

procedure TForm1.MarkScenarioModified;
begin
  FScenarioModified := True;
  UpdateScenarioDocumentCaption;
end;

function TForm1.SaveScenarioDocument: Boolean;
var
  Dialog: TSaveDialog;
  TargetFileName: string;
begin
  Result := False;
  TargetFileName := FScenarioFileName;
  if TargetFileName = '' then
  begin
    Dialog := TSaveDialog.Create(Self);
    try
      Dialog.Title := 'Save scenario';
      Dialog.Filter := 'Planetary System scenario (*.pscenario.json)|*.pscenario.json|JSON files (*.json)|*.json';
      Dialog.DefaultExt := 'pscenario.json';
      Dialog.FileName := 'scenario.pscenario.json';
      if not Dialog.Execute then
        Exit;
      TargetFileName := Dialog.FileName;
    finally
      Dialog.Free;
    end;
  end;

  try
    SaveScenarioToFile(FScenario, TargetFileName);
    FScenarioFileName := TargetFileName;
    FScenarioModified := False;
    UpdateScenarioDocumentCaption;
    SetStatusMessage('Scenario saved');
    Result := True;
  except
    on E: Exception do
      MessageDlg('The scenario could not be saved.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
end;

function TForm1.ConfirmScenarioReplacement: Boolean;
var
  Answer: Integer;
begin
  if not FScenarioModified then
    Exit(True);

  Answer := MessageDlg(
    'The current scenario has unsaved changes. Save them before continuing?',
    mtConfirmation, [mbYes, mbNo, mbCancel], 0);
  case Answer of
    mrYes: Result := SaveScenarioDocument;
    mrNo: Result := True;
  else
    Result := False;
  end;
end;

procedure TForm1.ApplyScenarioDocument(AScenario: TScenario;
  const AFileName: string);
var
  PreviousScenario: TScenario;
  I: Integer;
begin
  if AScenario = nil then
    raise EArgumentNilException.Create('AScenario');
  if FEngine.Status in [ssRunning, ssPaused] then
    raise EInvalidOperation.Create(
      'Stop the simulation before replacing the scenario.');

  PreviousScenario := FScenario;
  FScenario := AScenario;
  try
    RebuildEngineFromScenario;
  except
    FScenario := PreviousScenario;
    raise;
  end;

  PreviousScenario.Free;
  for I := 0 to FScenario.BodyCount - 1 do
    if FScenario.Bodies[I].Kind = bkStar then
    begin
      FView.SetReferenceBodyIndex(I);
      Break;
    end;
  FView.ResetCamera;
  FScenarioFileName := AFileName;
  FScenarioModified := False;
  FCreatePlanetMode := False;
  FCreateSatelliteMode := False;
  FSatelliteParentIndex := -1;
  UpdateScenarioDocumentCaption;
end;

procedure TForm1.NewScenarioClick(Sender: TObject);
var
  NewScenario: TScenario;
begin
  if FEngine.Status in [ssRunning, ssPaused] then
  begin
    SetStatusMessage('Stop the simulation before creating a new scenario');
    Exit;
  end;
  if not ConfirmScenarioReplacement then
    Exit;

  NewScenario := TScenario.Create;
  try
    ApplyScenarioDocument(NewScenario, '');
    NewScenario := nil;
    SetStatusMessage('New scenario');
  except
    on E: Exception do
      MessageDlg('A new scenario could not be created.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
  NewScenario.Free;
end;

procedure TForm1.OpenScenarioClick(Sender: TObject);
var
  Dialog: TOpenDialog;
  LoadedScenario: TScenario;
begin
  if FEngine.Status in [ssRunning, ssPaused] then
  begin
    SetStatusMessage('Stop the simulation before opening a scenario');
    Exit;
  end;

  Dialog := TOpenDialog.Create(Self);
  LoadedScenario := nil;
  try
    try
      Dialog.Title := 'Open scenario';
      Dialog.Filter := 'Planetary System scenario (*.pscenario.json)|*.pscenario.json|JSON files (*.json)|*.json';
      Dialog.Options := Dialog.Options + [ofFileMustExist];
      if not Dialog.Execute then
        Exit;

      LoadedScenario := LoadScenarioFromFile(Dialog.FileName);
      if not ConfirmScenarioReplacement then
        Exit;

      ApplyScenarioDocument(LoadedScenario, Dialog.FileName);
      LoadedScenario := nil;
      SetStatusMessage('Scenario opened');
    except
      on E: Exception do
        MessageDlg('The scenario could not be opened.' + sLineBreak +
          E.Message, mtError, [mbOK], 0);
    end;
  finally
    LoadedScenario.Free;
    Dialog.Free;
  end;
end;

procedure TForm1.SaveScenarioClick(Sender: TObject);
begin
  SaveScenarioDocument;
end;

procedure TForm1.RunSimulationClick(Sender: TObject);
var
  InitialState: TSystemState;
  SimulationWindow: TSimulationForm;
begin
  InitialState := TScenarioInitialStateBuilder.Build(FScenario);
  try
    SimulationWindow := TSimulationForm.CreateSimulation(Self, InitialState,
      FRunTimeStepDays, FTargetSimulationDaysPerSecond,
      FEngine.TrajectoryHistoryDays, FEngine.TrajectoryDistanceAU,
      FEngine.AdaptiveTrajectoryRecording, FEncounterInfluenceThreshold,
      FEncounterPredictionHorizonDays);
    try
      SimulationWindow.Show;
    except
      SimulationWindow.Free;
      raise;
    end;
  finally
    InitialState.Free;
  end;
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
      Checkpoint.ScenarioJSON := FScenario.ToJSON;
      if FEngine.Status = ssIdle then
        Checkpoint.TimeStepDays := FRunTimeStepDays;
      SaveCheckpointToFile(Checkpoint, Dialog.FileName);
    finally
      Checkpoint.Free;
    end;
    SetStatusMessage('Checkpoint saved');
  except
    on E: Exception do
      SetStatusMessage('Save failed: ' + E.Message);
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
  LoadedScenario: TScenario;
  NewEditorState: TSystemState;
begin
  LoadedScenario := nil;
  NewEditorState := nil;
  if FEngine.Status in [ssRunning, ssPaused] then
  begin
    SetStatusMessage('Stop the simulation before loading');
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
    if not ConfirmScenarioReplacement then
    begin
      Dialog.Free;
      Exit;
    end;

    Checkpoint := LoadCheckpointFromFile(Dialog.FileName);
    try
      LoadedScenario := TScenario.FromJSON(Checkpoint.ScenarioJSON);
      ValidateScenarioAgainstCheckpoint(LoadedScenario, Checkpoint.State);
      NewEditorState := TScenarioInitialStateBuilder.Build(LoadedScenario);
      NewEngine := TSimulationEngine.Create(Checkpoint.State);
      try
        NewEngine.RestoreCheckpoint(Checkpoint);
        NewEngine.AdaptiveTrajectoryRecording :=
          FEngine.AdaptiveTrajectoryRecording;
        NewEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
        NewEngine.EncounterPredictionHorizonDays :=
          FEncounterPredictionHorizonDays;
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
      FreeAndNil(FScenario);
      FScenario := LoadedScenario;
      LoadedScenario := nil;
      FreeAndNil(FEditorState);
      FEditorState := NewEditorState;
      NewEditorState := nil;
      FScenarioFileName := '';
      FScenarioModified := False;
      UpdateScenarioDocumentCaption;
      PopulateObjectTree;

      FRunTimeStepDays := Checkpoint.TimeStepDays;
      SaveTimeStepSettings(FRunTimeStepDays, FTimeStepDisplayUnit);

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
//      FAdaptivePlaybackRate := Max(0.001, FTargetSimulationDaysPerSecond);
      FStartButton.Enabled := FScenario.CentralStarId <> 0;
      FPauseButton.Enabled := False;
      FStopButton.Enabled := False;
      FPauseButton.Caption := 'Pause';

      Snapshot := FEngine.GetSnapshot(Trajectories);
      try
        FView.UpdateState(Snapshot, Trajectories, FEngine.TrajectoryHistoryDays);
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
      LoadedScenario.Free;
      NewEditorState.Free;
    end;
  except
    on E: Exception do
    begin
      SetStatusMessage('Load failed: ' + E.Message);
      MessageDlg('The checkpoint could not be loaded.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
    end;
  end;
  Dialog.Free;
end;

procedure TForm1.SettingsButtonClick(Sender: TObject);
var
  HistoryDays, DistanceAU, TimeStepDays: Double;
  AdaptiveRecording: Boolean;
  InfluenceThreshold, PredictionHorizonDays: Double;
begin
  if not Assigned(FEngine) then
    Exit;
  HistoryDays := FEngine.TrajectoryHistoryDays;
  DistanceAU := FEngine.TrajectoryDistanceAU;
  AdaptiveRecording := FEngine.AdaptiveTrajectoryRecording;
  TimeStepDays := FRunTimeStepDays;
  InfluenceThreshold := FEncounterInfluenceThreshold;
  PredictionHorizonDays := FEncounterPredictionHorizonDays;
  if not ExecuteTrajectorySettings(HistoryDays, DistanceAU, TimeStepDays,
    InfluenceThreshold, PredictionHorizonDays, AdaptiveRecording,
    FTimeStepDisplayUnit) then
    Exit;
  FRunTimeStepDays := TimeStepDays;
  FEncounterInfluenceThreshold := InfluenceThreshold;
  FEncounterPredictionHorizonDays := PredictionHorizonDays;
  FEngine.EncounterInfluenceThreshold := FEncounterInfluenceThreshold;
  FEngine.EncounterPredictionHorizonDays := FEncounterPredictionHorizonDays;
  FEngine.TrajectoryHistoryDays := HistoryDays;
  FEngine.TrajectoryDistanceAU := DistanceAU;
  FEngine.AdaptiveTrajectoryRecording := AdaptiveRecording;
  SaveTrajectorySettings(HistoryDays, DistanceAU, AdaptiveRecording);
  SaveTimeStepSettings(FRunTimeStepDays, FTimeStepDisplayUnit);
  SaveEncounterSettings(FEncounterInfluenceThreshold,
    FEncounterPredictionHorizonDays);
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
begin
  FTargetSimulationDaysPerSecond := FSpeedTrackBar.Position;
  if Assigned(FEngine) and
     (FEngine.Status in [ssRunning, ssPaused]) then
    FEngine.TargetSimulationDaysPerSecond := FTargetSimulationDaysPerSecond;
  UpdateSpeedLabel;
  UpdateStatus;
end;

procedure TForm1.UpdateSpeedLabel;
var
  TargetText: string;
begin
  if not Assigned(FSpeedTrackBar) then
    Exit;

  if FTargetSimulationDaysPerSecond <= 0.0 then
    TargetText := 'Maximum'
  else
    TargetText := Format('Target %.0f', [FTargetSimulationDaysPerSecond]);

  FSpeedLabel.Caption := Format('%s | actual %.1f days/s',
    [TargetText, FActualSimulationDaysPerSecond]);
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
  MaximumVisibleEvents = 200;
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
    // The journal snapshot is chronological; display newest events first.
    for I := High(Events) downto FirstIndex do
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
    FView.UpdateState(Snapshot, Trajectories, FEngine.TrajectoryHistoryDays);
    FDisplayedTimeDays := Snapshot.TimeDays;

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
      SetStatusMessage(FStatusBar.Panels[0].Text + ' | ' + FEngine.ErrorMessage);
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

  FStatusBar.Panels[0].Text := StatusText;
  FStatusBar.Panels[1].Text := Format('Time: %.2f days', [FDisplayedTimeDays]);
  FStatusBar.Panels[2].Text := Format('Steps: %s',
    [FormatFloat('0', FEngine.CompletedSteps)]);
end;

procedure TForm1.SetStatusMessage(const AText: string);
begin
  if Assigned(FStatusBar) and (FStatusBar.Panels.Count > 0) then
    FStatusBar.Panels[0].Text := AText;
end;

end.
