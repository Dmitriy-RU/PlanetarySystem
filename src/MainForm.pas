unit MainForm;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Graphics,
  Vcl.Dialogs,
  Vcl.Menus,
  Winapi.Messages,
  PlanetarySystem.UI.WindowPlacement,
  SimulationForm,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.NumericFormat,
  PlanetarySystem.Simulation.Scenario,
  PlanetarySystem.Simulation.ScenarioPersistence,
  PlanetarySystem.Simulation.InitialState,
  PlanetarySystem.Physics.Orbits.Elements,
  PlanetarySystem.Visualization.View2D,
  PlanetarySystem.Simulation.Catalog,
  PlanetarySystem.UI.BodyCatalogForm;

type
  TForm1 = class(TForm)
  private
    FEditorState: TSystemState;
    FScenario: TScenario;
    FMainPlacementRestored: Boolean;
    FWasMinimized: Boolean;
    FView: TSystemView;
    FMainMenu: TMainMenu;
    FFileMenu: TMenuItem;
    FWindowMenu: TMenuItem;
    FRestoreSimulationWindowsMenuItem: TMenuItem;
    FNewScenarioMenuItem: TMenuItem;
    FOpenScenarioMenuItem: TMenuItem;
    FSaveScenarioMenuItem: TMenuItem;
    FRunSimulationMenuItem: TMenuItem;
    FScenarioFileName: string;
    FScenarioModified: Boolean;
    FToolbar: TPanel;
    FMainContentPanel: TPanel;
    FObjectPanel: TPanel;
    FPropertyPanel: TPanel;
    FPropertyHeader: TLabel;
    FPropertyScrollBox: TScrollBox;
    FPropertyEditMode: Boolean;
    FPropertyEditingBodyId: TBodyId;
    FPropertyNameEdit: TEdit;
    FPropertyMassEdit: TEdit;
    FPropertyRadiusEdit: TEdit;
    FWorkspaceSplitter: TSplitter;
    FObjectTree: TTreeView;
    FObjectSearchEdit: TEdit;
    FSelectedBodyId: TBodyId;
    FObjectTreeInitialized: Boolean;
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
    FResetViewButton: TButton;
    FCreatePlanetButton: TButton;
    FCreateSatelliteButton: TButton;
    FOrbitDisplayCombo: TComboBox;
    FShowSatelliteOrbitsCheck: TCheckBox;
    FShowApsisMarkersCheck: TCheckBox;
    FOpenCatalogButton: TButton;
    FBodyCatalogForm: TBodyCatalogForm;
    FPendingCatalogEntry: TBodyCatalogEntry;
    FHasPendingCatalogEntry: Boolean;
    procedure OrbitDisplayChange(Sender: TObject);
    procedure ShowSatelliteOrbitsChange(Sender: TObject);
    procedure ShowApsisMarkersChange(Sender: TObject);
    procedure OpenCatalogClick(Sender: TObject);
    procedure CatalogEntryChosen(Sender: TObject;
      const AEntry: TBodyCatalogEntry);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function ShowBodyCreationDialog(const ATitle, ADistancePrompt: string;
      var AValues: array of string): Boolean;
    procedure UpdateCreateSatelliteButton;
    function CalculateParentHillRadiusAU(const AParentIndex: Integer): Double;
    procedure ResetViewButtonClick(Sender: TObject);
    procedure NewScenarioClick(Sender: TObject);
    procedure OpenScenarioClick(Sender: TObject);
    procedure SaveScenarioClick(Sender: TObject);
    procedure RunSimulationClick(Sender: TObject);
    procedure RestoreSimulationWindowsClick(Sender: TObject);
    procedure RestoreSimulationWindows;
    procedure WMSize(var Message: TWMSize); message WM_SIZE;
    function SaveScenarioDocument: Boolean;
    function ConfirmScenarioReplacement: Boolean;
    procedure ApplyScenarioDocument(AScenario: TScenario;
      const AFileName: string);
    procedure MarkScenarioModified;
    procedure UpdateScenarioDocumentCaption;
    procedure ObjectTreeChange(Sender: TObject; Node: TTreeNode);
    procedure ObjectSearchChange(Sender: TObject);
    function BodyIndexFromNode(const ANode: TTreeNode): Integer;
    procedure ObjectTreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ObjectTreePopupPopup(Sender: TObject);
    procedure DeleteBodyClick(Sender: TObject);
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
    procedure RebuildEditorStateFromScenario;
    function ScenarioMatchesEditorState: Boolean;
    procedure ViewBodySelected(Sender: TObject; ABodyIndex: Integer);
    procedure SetStatusMessage(const AText: string);
    function ScenarioViewSettingsFileName(const AScenarioFileName: string): string;
    function SaveScenarioViewSettings(const AScenarioFileName: string): Boolean;
    procedure LoadScenarioViewSettings(const AScenarioFileName: string);
    procedure PopulateObjectTree;
    procedure UpdatePropertyPanel;
    procedure PropertyEditClick(Sender: TObject);
    procedure PropertyApplyClick(Sender: TObject);
    procedure PropertyCancelClick(Sender: TObject);
    procedure AddPropertySection(const ACaption: string; var ATop: Integer);
    procedure AddPropertyValue(const ACaption, AValue: string; var ATop: Integer);
  published
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  public
    destructor Destroy; override;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

uses
  System.Math,
  System.IOUtils,
  System.JSON,
  Winapi.Windows;

const
  SolarMassPerEarthMass = 3.0034896149156E-6;
  AUInMillionKilometers = 149.5978707;
  KilometersPerAU = 149597870.7;

type
  TBodyPropertiesDialog = class(TForm)
  private
    FLabels: array[0..16] of TLabel;
    FEdits: array[0..16] of TEdit;
    FOrbitMode: TComboBox;
    FSizeMode: TComboBox;
    FPrograde: TComboBox;
    FSections: array[0..2] of TLabel;
    procedure UpdateVisibility(Sender: TObject);
  public
    class function Execute(AOwner: TComponent; var AValues: array of string;
      const APrompts: array of string): Boolean; static;
  end;

procedure TBodyPropertiesDialog.UpdateVisibility(Sender: TObject);
var
  IsKeplerian: Boolean;
  SizeMode: Integer;
  I: Integer;
  RowTop: Integer;
  SectionAdded: Boolean;

  procedure AddSection(const AIndex: Integer; const ACaption: string);
  begin
    FSections[AIndex].Caption := ACaption;
    FSections[AIndex].SetBounds(12, RowTop, 634, 20);
    FSections[AIndex].Visible := True;
    Inc(RowTop, 25);
  end;

begin
  IsKeplerian := FOrbitMode.ItemIndex = 0;
  SizeMode := FSizeMode.ItemIndex;

  FLabels[4].Visible := IsKeplerian;
  FSizeMode.Visible := IsKeplerian;

  for I := 5 to 8 do
  begin
    FLabels[I].Visible := IsKeplerian and
      (((I = 5) and (SizeMode = 0)) or
       ((I = 6) and (SizeMode = 1)) or
       ((I = 7) and ((SizeMode = 2) or (SizeMode = 4))) or
       ((I = 8) and ((SizeMode = 3) or (SizeMode = 4))));
    FEdits[I].Visible := FLabels[I].Visible;
  end;

  FLabels[9].Visible := IsKeplerian;
  FEdits[9].Visible := IsKeplerian;
  for I := 13 to 16 do
    FLabels[I].Visible := not IsKeplerian;
  for I := 13 to 15 do
    FEdits[I].Visible := not IsKeplerian;
  FPrograde.Visible := not IsKeplerian;

  for I := 0 to 2 do
    FSections[I].Visible := False;

  // Rebuild the card by logical sections; hidden fields leave no empty rows.
  RowTop := 10;
  AddSection(0, 'General properties');
  SectionAdded := False;
  for I := 0 to 16 do
    if FLabels[I].Visible then
    begin
      if I = 3 then
        AddSection(1, 'Orbit definition')
      else if not SectionAdded and
        (((IsKeplerian) and (I >= 5) and (I <= 12)) or
         ((not IsKeplerian) and (I = 13))) then
      begin
        if IsKeplerian then
          AddSection(2, 'Keplerian orbital elements')
        else
          AddSection(2, 'Initial position and velocity');
        SectionAdded := True;
      end;

      FLabels[I].SetBounds(FLabels[I].Left, RowTop + 2,
        FLabels[I].Width, FLabels[I].Height);

      if I = 3 then
        FOrbitMode.SetBounds(FOrbitMode.Left, RowTop,
          FOrbitMode.Width, FOrbitMode.Height)
      else if I = 4 then
        FSizeMode.SetBounds(FSizeMode.Left, RowTop,
          FSizeMode.Width, FSizeMode.Height)
      else if I = 16 then
        FPrograde.SetBounds(FPrograde.Left, RowTop,
          FPrograde.Width, FPrograde.Height)
      else
        FEdits[I].SetBounds(FEdits[I].Left, RowTop,
          FEdits[I].Width, FEdits[I].Height);

      Inc(RowTop, 30);
    end;
end;

class function TBodyPropertiesDialog.Execute(AOwner: TComponent;
  var AValues: array of string; const APrompts: array of string): Boolean;
var
  Dialog: TBodyPropertiesDialog;
  OkButton, CancelButton: TButton;
  I: Integer;
begin
  Result := False;
  if (Length(AValues) < 17) or (Length(APrompts) < 17) then
    Exit;

  Dialog := TBodyPropertiesDialog.CreateNew(AOwner);
  try
    Dialog.BorderStyle := bsSizeable;
    Dialog.Position := poOwnerFormCenter;
    Dialog.Caption := 'Object properties and orbit';
    Dialog.ClientWidth := 660;
    Dialog.ClientHeight := 500;
    Dialog.Constraints.MinWidth := 690;
    Dialog.Constraints.MinHeight := 520;
    Dialog.Font.Name := 'Segoe UI';
    Dialog.Font.Size := 9;

    for I := 0 to 2 do
    begin
      Dialog.FSections[I] := TLabel.Create(Dialog);
      Dialog.FSections[I].Parent := Dialog;
      Dialog.FSections[I].Font.Style := [fsBold];
      Dialog.FSections[I].SetBounds(12, 10, 634, 20);
      Dialog.FSections[I].Visible := False;
    end;

    for I := 0 to 16 do
    begin
      Dialog.FLabels[I] := TLabel.Create(Dialog);
      Dialog.FLabels[I].Parent := Dialog;
      Dialog.FLabels[I].SetBounds(12, 12 + I * 32, 310, 22);
      Dialog.FLabels[I].Caption := APrompts[I];

      if I = 3 then
      begin
        Dialog.FOrbitMode := TComboBox.Create(Dialog);
        Dialog.FOrbitMode.Parent := Dialog;
        Dialog.FOrbitMode.SetBounds(330, 8 + I * 32, 316, 26);
        Dialog.FOrbitMode.Anchors := [akLeft, akTop, akRight];
        Dialog.FOrbitMode.Style := csDropDownList;
        Dialog.FOrbitMode.Items.Add('Keplerian elements');
        Dialog.FOrbitMode.Items.Add('Initial position and velocity');
        Dialog.FOrbitMode.ItemIndex := StrToIntDef(AValues[I], 0);
        Dialog.FOrbitMode.OnChange := Dialog.UpdateVisibility;
      end
      else if I = 4 then
      begin
        Dialog.FSizeMode := TComboBox.Create(Dialog);
        Dialog.FSizeMode.Parent := Dialog;
        Dialog.FSizeMode.SetBounds(330, 8 + I * 32, 316, 26);
        Dialog.FSizeMode.Anchors := [akLeft, akTop, akRight];
        Dialog.FSizeMode.Style := csDropDownList;
        Dialog.FSizeMode.Items.Add('Semi-major axis');
        Dialog.FSizeMode.Items.Add('Orbital period');
        Dialog.FSizeMode.Items.Add('Periapsis distance');
        Dialog.FSizeMode.Items.Add('Apoapsis distance');
        Dialog.FSizeMode.Items.Add('Periapsis and apoapsis');
        Dialog.FSizeMode.ItemIndex := StrToIntDef(AValues[I], 0);
        Dialog.FSizeMode.OnChange := Dialog.UpdateVisibility;
      end
      else if I = 16 then
      begin
        Dialog.FPrograde := TComboBox.Create(Dialog);
        Dialog.FPrograde.Parent := Dialog;
        Dialog.FPrograde.SetBounds(330, 8 + I * 32, 316, 26);
        Dialog.FPrograde.Anchors := [akLeft, akTop, akRight];
        Dialog.FPrograde.Style := csDropDownList;
        Dialog.FPrograde.Items.Add('Prograde');
        Dialog.FPrograde.Items.Add('Retrograde');
        if StrToIntDef(AValues[I], 1) = 0 then
          Dialog.FPrograde.ItemIndex := 1
        else
          Dialog.FPrograde.ItemIndex := 0;
      end
      else
      begin
        Dialog.FEdits[I] := TEdit.Create(Dialog);
        Dialog.FEdits[I].Parent := Dialog;
        Dialog.FEdits[I].SetBounds(330, 8 + I * 32, 316, 26);
        Dialog.FEdits[I].Anchors := [akLeft, akTop, akRight];
        Dialog.FEdits[I].Text := AValues[I];
      end;
    end;

    OkButton := TButton.Create(Dialog);
    OkButton.Parent := Dialog;
    OkButton.SetBounds(454, 450, 90, 30);
    OkButton.Anchors := [akRight, akBottom];
    OkButton.Caption := 'OK';
    OkButton.ModalResult := mrOk;
    OkButton.Default := True;

    CancelButton := TButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(554, 450, 90, 30);
    CancelButton.Anchors := [akRight, akBottom];
    CancelButton.Caption := 'Cancel';
    CancelButton.ModalResult := mrCancel;
    CancelButton.Cancel := True;

    Dialog.UpdateVisibility(nil);
    Dialog.ActiveControl := Dialog.FEdits[0];
    if Dialog.ShowModal = mrOk then
    begin
      for I := 0 to 16 do
        if I = 3 then
          AValues[I] := IntToStr(Dialog.FOrbitMode.ItemIndex)
        else if I = 4 then
          AValues[I] := IntToStr(Dialog.FSizeMode.ItemIndex)
        else if I = 16 then
        begin
          if Dialog.FPrograde.ItemIndex = 0 then
            AValues[I] := '1'
          else
            AValues[I] := '0';
        end
        else
          AValues[I] := Dialog.FEdits[I].Text;
      Result := True;
    end;
  finally
    Dialog.Free;
  end;
end;


destructor TForm1.Destroy;
begin
  if Assigned(FBodyCatalogForm) then
    SaveWindowPlacement(FBodyCatalogForm, 'BodyCatalog');
  SaveWindowPlacement(Self, 'Main');
  FreeAndNil(FEditorState);
  FreeAndNil(FScenario);
  inherited;
end;

procedure TForm1.PopulateObjectTree;
var
  RootNode, ParentNode, BodyNode: TTreeNode;
  GroupNodes: TArray<TTreeNode>;
  BodyNodes: TArray<TTreeNode>;
  BodyVisible: TArray<Boolean>;
  ExpandedGroupNames: TArray<string>;
  ExpandedBodyIds: TArray<TBodyId>;
  SelectedId: TBodyId;
  Body, ParentBody: TScenarioBody;
  QueryText, BodyName: string;
  I, J, ParentIndex: Integer;
  WasExpanded: Boolean;
begin
  if not Assigned(FScenario) or not Assigned(FObjectTree) then
    Exit;

  SelectedId := FSelectedBodyId;
  if (SelectedId = 0) and Assigned(FObjectTree.Selected) then
  begin
    I := BodyIndexFromNode(FObjectTree.Selected);
    if I >= 0 then
      SelectedId := FScenario.Bodies[I].Id;
  end;

  SetLength(ExpandedGroupNames, 0);
  SetLength(ExpandedBodyIds, 0);
  ParentNode := FObjectTree.Items.GetFirstNode;
  while ParentNode <> nil do
  begin
    if ParentNode.Expanded then
    begin
      if (ParentNode.Level = 1) and (ParentNode.Data = nil) then
      begin
        J := Length(ExpandedGroupNames);
        SetLength(ExpandedGroupNames, J + 1);
        ExpandedGroupNames[J] := ParentNode.Text;
      end
      else if ParentNode.Data <> nil then
      begin
        J := Length(ExpandedBodyIds);
        SetLength(ExpandedBodyIds, J + 1);
        ExpandedBodyIds[J] := TScenarioBody(ParentNode.Data).Id;
      end;
    end;
    ParentNode := ParentNode.GetNext;
  end;

  QueryText := UpperCase(Trim(FObjectSearchEdit.Text));
  SetLength(BodyVisible, FScenario.BodyCount);
  SetLength(BodyNodes, FScenario.BodyCount);
  SetLength(GroupNodes, FScenario.GroupCount);
  for I := 0 to FScenario.BodyCount - 1 do
  begin
    BodyName := UpperCase(FScenario.Bodies[I].Name);
    BodyVisible[I] := (QueryText = '') or
      (Pos(QueryText, BodyName) > 0);
    if (QueryText <> '') and not BodyVisible[I] and
       (FScenario.Bodies[I].Kind <> bkStar) and
       (FScenario.Bodies[I].Kind <> bkNaturalSatellite) then
      for J := 0 to FScenario.GroupCount - 1 do
        if (FScenario.Groups[J].Id = FScenario.Bodies[I].GroupId) and
           (Pos(QueryText, UpperCase(FScenario.Groups[J].Name)) > 0) then
        begin
          BodyVisible[I] := True;
          Break;
        end;
  end;

  // A matching satellite also makes its parent planet visible.
  if QueryText <> '' then
    for I := 0 to FScenario.BodyCount - 1 do
      if (FScenario.Bodies[I].Kind = bkNaturalSatellite) and BodyVisible[I] then
      begin
        ParentBody := FScenario.FindBody(FScenario.Bodies[I].ParentBodyId);
        if ParentBody <> nil then
          for J := 0 to FScenario.BodyCount - 1 do
            if FScenario.Bodies[J].Id = ParentBody.Id then
            begin
              BodyVisible[J] := True;
              Break;
            end;
      end;

  FUpdatingObjectSelection := True;
  FObjectTree.Items.BeginUpdate;
  try
    FObjectTree.Items.Clear;
    RootNode := FObjectTree.Items.Add(nil, 'System');

    for I := 0 to FScenario.GroupCount - 1 do
    begin
      WasExpanded := (QueryText <> '') or not FObjectTreeInitialized;
      for J := 0 to High(ExpandedGroupNames) do
        if ExpandedGroupNames[J] = FScenario.Groups[I].Name then
          WasExpanded := True;

      ParentNode := nil;
      for J := 0 to FScenario.BodyCount - 1 do
        if (FScenario.Bodies[J].Kind <> bkStar) and
           (FScenario.Bodies[J].Kind <> bkNaturalSatellite) and
           (FScenario.Bodies[J].GroupId = FScenario.Groups[I].Id) and
           BodyVisible[J] then
        begin
          ParentNode := RootNode;
          Break;
        end;

      if ParentNode <> nil then
      begin
        GroupNodes[I] := FObjectTree.Items.AddChild(
          RootNode, FScenario.Groups[I].Name);
        GroupNodes[I].Data := nil;
        if WasExpanded then
          GroupNodes[I].Expand(False);
      end;
    end;

    // Add the central star and planets. Tree node data points to the
    // scenario object; selection is resolved through its persistent ID.
    for I := 0 to FScenario.BodyCount - 1 do
    begin
      Body := FScenario.Bodies[I];
      if (Body.Kind = bkNaturalSatellite) or not BodyVisible[I] then
        Continue;

      BodyName := Body.Name;
      if BodyName = '' then
        BodyName := Format('Body %d', [I + 1]);

      ParentNode := RootNode;
      if Body.Kind <> bkStar then
        for J := 0 to FScenario.GroupCount - 1 do
          if FScenario.Groups[J].Id = Body.GroupId then
          begin
            if GroupNodes[J] <> nil then
              ParentNode := GroupNodes[J];
            Break;
          end;

      BodyNodes[I] := FObjectTree.Items.AddChild(ParentNode, BodyName);
      BodyNodes[I].Data := Pointer(Body);
    end;

    // Natural satellites are nested beneath their parent planet.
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

      if (QueryText <> '') and not BodyVisible[I] and
         ((ParentIndex < 0) or not BodyVisible[ParentIndex]) then
        Continue;

      ParentNode := RootNode;
      if (ParentIndex >= 0) and (BodyNodes[ParentIndex] <> nil) then
        ParentNode := BodyNodes[ParentIndex];

      BodyName := Body.Name;
      if BodyName = '' then
        BodyName := Format('Body %d', [I + 1]);

      BodyNodes[I] := FObjectTree.Items.AddChild(ParentNode, BodyName);
      BodyNodes[I].Data := Pointer(Body);
      if QueryText <> '' then
        ParentNode.Expand(False);
    end;

    RootNode.Expand(False);
    BodyNode := FObjectTree.Items.GetFirstNode;
    while BodyNode <> nil do
    begin
      if BodyNode.Data <> nil then
        for I := 0 to High(ExpandedBodyIds) do
          if TScenarioBody(BodyNode.Data).Id = ExpandedBodyIds[I] then
          begin
            BodyNode.Expand(False);
            Break;
          end;
      I := BodyIndexFromNode(BodyNode);
      if (SelectedId <> 0) and (I >= 0) and
         (FScenario.Bodies[I].Id = SelectedId) then
        FObjectTree.Selected := BodyNode;
      BodyNode := BodyNode.GetNext;
    end;
  finally
    FObjectTree.Items.EndUpdate;
    FUpdatingObjectSelection := False;
  end;
  FSelectedBodyId := SelectedId;
  FObjectTreeInitialized := True;
  UpdateCreateSatelliteButton;
  UpdatePropertyPanel;
end;

function TForm1.BodyIndexFromNode(const ANode: TTreeNode): Integer;
var
  I: Integer;
  BodyId: TBodyId;
begin
  Result := -1;
  if (ANode = nil) or (ANode.Data = nil) or not Assigned(FScenario) then
    Exit;

  // Resolve by persistent identity so a node from the previous scenario
  // instance can still be matched while a replacement tree is being built.
  BodyId := TScenarioBody(ANode.Data).Id;
  for I := 0 to FScenario.BodyCount - 1 do
    if FScenario.Bodies[I].Id = BodyId then
      Exit(I);
end;

procedure TForm1.ObjectSearchChange(Sender: TObject);
begin
  PopulateObjectTree;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  Caption := 'Planetary System Simulator';
  Position := poDesigned;
  KeyPreview := True;
  OnKeyDown := FormKeyDown;
  OnCloseQuery := FormCloseQuery;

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

  FWindowMenu := TMenuItem.Create(FMainMenu);
  FWindowMenu.Caption := '&Window';
  FMainMenu.Items.Add(FWindowMenu);
  FRestoreSimulationWindowsMenuItem := TMenuItem.Create(FMainMenu);
  FRestoreSimulationWindowsMenuItem.Caption := 'Restore simulation windows';
  FRestoreSimulationWindowsMenuItem.OnClick := RestoreSimulationWindowsClick;
  FWindowMenu.Add(FRestoreSimulationWindowsMenuItem);

  Menu := FMainMenu;
  FScenarioFileName := '';
  FScenarioModified := False;

  FToolbar := TPanel.Create(Self);
  FToolbar.Parent := Self;
  FToolbar.Align := alTop;
  FToolbar.Height := 44;
  FToolbar.BevelOuter := bvNone;
  FToolbar.ParentBackground := False;
  FToolbar.Color := clBtnFace;

  FResetViewButton := TButton.Create(Self);
  FResetViewButton.Parent := FToolbar;
  FResetViewButton.SetBounds(8, 6, 90, 30);
  FResetViewButton.Caption := 'Reset view';
  FResetViewButton.OnClick := ResetViewButtonClick;

  FCreatePlanetButton := TButton.Create(Self);
  FCreatePlanetButton.Parent := FToolbar;
  FCreatePlanetButton.SetBounds(108, 6, 112, 30);
  FCreatePlanetButton.Caption := 'Create planet';
  FCreatePlanetButton.Enabled := False;
  FCreatePlanetButton.OnClick := WorkspaceCreatePlanetClick;

  FCreateSatelliteButton := TButton.Create(Self);
  FCreateSatelliteButton.Parent := FToolbar;
  FCreateSatelliteButton.SetBounds(226, 6, 126, 30);
  FCreateSatelliteButton.Caption := 'Create satellite';
  FCreateSatelliteButton.Enabled := False;
  FCreateSatelliteButton.OnClick := WorkspaceCreateSatelliteClick;

  FOrbitDisplayCombo := TComboBox.Create(Self);
  FOrbitDisplayCombo.Parent := FToolbar;
  FOrbitDisplayCombo.SetBounds(362, 8, 142, 26);
  FOrbitDisplayCombo.Style := csDropDownList;
  FOrbitDisplayCombo.Items.Add('All orbits');
  FOrbitDisplayCombo.Items.Add('Selected orbit');
  FOrbitDisplayCombo.Items.Add('No orbits');
  FOrbitDisplayCombo.ItemIndex := 0;
  FOrbitDisplayCombo.OnChange := OrbitDisplayChange;

  FShowSatelliteOrbitsCheck := TCheckBox.Create(Self);
  FShowSatelliteOrbitsCheck.Parent := FToolbar;
  FShowSatelliteOrbitsCheck.SetBounds(514, 10, 118, 22);
  FShowSatelliteOrbitsCheck.Caption := 'Satellite orbits';
  FShowSatelliteOrbitsCheck.Checked := True;
  FShowSatelliteOrbitsCheck.OnClick := ShowSatelliteOrbitsChange;

  FShowApsisMarkersCheck := TCheckBox.Create(Self);
  FShowApsisMarkersCheck.Parent := FToolbar;
  FShowApsisMarkersCheck.SetBounds(638, 10, 112, 22);
  FShowApsisMarkersCheck.Caption := 'Apsis markers';
  FShowApsisMarkersCheck.Checked := True;
  FShowApsisMarkersCheck.OnClick := ShowApsisMarkersChange;

  FOpenCatalogButton := TButton.Create(Self);
  FOpenCatalogButton.Parent := FToolbar;
  FOpenCatalogButton.SetBounds(760, 6, 100, 30);
  FOpenCatalogButton.Caption := 'Catalog...';
  FOpenCatalogButton.OnClick := OpenCatalogClick;

  FStatusBar := TStatusBar.Create(Self);
  FStatusBar.Parent := Self;
  FStatusBar.Align := alBottom;
  FStatusBar.SimplePanel := True;
  FStatusBar.SimpleText := 'Ready';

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

  FObjectSearchEdit := TEdit.Create(Self);
  FObjectSearchEdit.Parent := FObjectPanel;
  FObjectSearchEdit.Align := alTop;
  FObjectSearchEdit.Height := 28;
  FObjectSearchEdit.TextHint := 'Search objects...';
  FObjectSearchEdit.OnChange := ObjectSearchChange;

  FObjectTree := TTreeView.Create(Self);
  FObjectTree.Parent := FObjectPanel;
  FObjectTree.Align := alClient;
  FObjectTree.ReadOnly := True;
  FObjectTree.HideSelection := False;
  FObjectTree.ShowRoot := True;
  FObjectTree.ShowLines := True;
  FObjectTree.ShowButtons := True;
  FObjectTree.Indent := 20;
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
  FDeleteMenuItem.OnClick := DeleteBodyClick;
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

  FPropertyPanel := TPanel.Create(Self);
  FPropertyPanel.Parent := FMainContentPanel;
  FPropertyPanel.Align := alRight;
  FPropertyPanel.Width := 300;
  FPropertyPanel.BevelOuter := bvNone;
  FPropertyPanel.Caption := '';

  FPropertyHeader := TLabel.Create(Self);
  FPropertyHeader.Parent := FPropertyPanel;
  FPropertyHeader.Align := alTop;
  FPropertyHeader.Height := 36;
  FPropertyHeader.Layout := tlCenter;
  FPropertyHeader.Margins.Left := 10;
  FPropertyHeader.Margins.Right := 8;
  FPropertyHeader.Caption := 'Properties';
  FPropertyHeader.Font.Style := [fsBold];

  FPropertyScrollBox := TScrollBox.Create(Self);
  FPropertyScrollBox.Parent := FPropertyPanel;
  FPropertyScrollBox.Align := alClient;
  FPropertyScrollBox.BorderStyle := bsNone;
  FPropertyScrollBox.HorzScrollBar.Visible := False;

  FView := TSystemView.Create(Self);
  FView.SetOrbitDisplayMode(odmAll);
  FView.SetSatelliteOrbitPathsVisible(True);
  FView.SetApsisMarkersVisible(True);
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
  FWorkspaceDeleteMenuItem.OnClick := DeleteBodyClick;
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

  FScenario := TScenario.Create;
  FEditorState := TScenarioInitialStateBuilder.Build(FScenario);
  FView.UpdateState(FEditorState, nil, 0.0);
  PopulateObjectTree;
  UpdateScenarioDocumentCaption;
end;


procedure TForm1.OpenCatalogClick(Sender: TObject);
begin
  if not Assigned(FBodyCatalogForm) then
  begin
    FBodyCatalogForm := TBodyCatalogForm.Create(Self);
    FBodyCatalogForm.OnEntryChosen := CatalogEntryChosen;
  end;
  FBodyCatalogForm.Show;
  FBodyCatalogForm.BringToFront;
end;

procedure TForm1.CatalogEntryChosen(Sender: TObject;
  const AEntry: TBodyCatalogEntry);
var
  I: Integer;
  ParentBody: TScenarioBody;
  Node: TTreeNode;
begin
  if not Assigned(FScenario) then
    Exit;

  // A catalog choice replaces any active manual or previous catalog placement.
  if FCreatePlanetMode or FCreateSatelliteMode then
  begin
    FCreatePlanetMode := False;
    FCreateSatelliteMode := False;
    FSatelliteParentIndex := -1;
    FView.SetPlacementMode(False);
    FView.SetHillRadiusOverlay(-1, 0.0);
    FCreatePlanetButton.Caption := 'Create planet';
    FCreateSatelliteButton.Caption := 'Create satellite';
  end;

  FPendingCatalogEntry := AEntry;
  FHasPendingCatalogEntry := True;

  if AEntry.Kind = bkStar then
  begin
    if FScenario.CentralStarId <> 0 then
    begin
      FHasPendingCatalogEntry := False;
      MessageDlg('The current scenario already has a central star. ' +
        'The current model supports one central star only.',
        mtInformation, [mbOK], 0);
      Exit;
    end;
    WorkspaceCreateCentralStarClick(nil);
    FHasPendingCatalogEntry := False;
    Exit;
  end;

  if FScenario.CentralStarId = 0 then
  begin
    FHasPendingCatalogEntry := False;
    MessageDlg('Create a central star before adding this object.',
      mtInformation, [mbOK], 0);
    Exit;
  end;

  if AEntry.Kind = bkNaturalSatellite then
  begin
    ParentBody := nil;
    for I := 0 to FScenario.BodyCount - 1 do
      if SameText(FScenario.Bodies[I].Name, AEntry.ParentName) and
         (FScenario.Bodies[I].Kind = bkPlanet) then
      begin
        ParentBody := FScenario.Bodies[I];
        Break;
      end;
    if ParentBody = nil then
    begin
      FHasPendingCatalogEntry := False;
      MessageDlg('Add the parent planet "' + AEntry.ParentName +
        '" before adding this satellite.', mtInformation, [mbOK], 0);
      Exit;
    end;
    FSelectedBodyId := ParentBody.Id;
    Node := FObjectTree.Items.GetFirstNode;
    while Node <> nil do
    begin
      if BodyIndexFromNode(Node) = I then
      begin
        FObjectTree.Selected := Node;
        Break;
      end;
      Node := Node.GetNext;
    end;
    if Node = nil then
    begin
      FView.SelectBodyByIndex(I);
      UpdateCreateSatelliteButton;
      UpdatePropertyPanel;
    end;
    FSatelliteParentIndex := I;
    WorkspaceCreateSatelliteClick(nil);
    SetStatusMessage('Move the pointer and click to place ' + AEntry.Name +
      ' around ' + ParentBody.Name + '; Esc cancels');
  end
  else
  begin
    WorkspaceCreatePlanetClick(nil);
    SetStatusMessage('Move the pointer and click to place ' + AEntry.Name +
      '; Esc cancels');
  end;
end;

procedure TForm1.OrbitDisplayChange(Sender: TObject);
begin
  case FOrbitDisplayCombo.ItemIndex of
    0: FView.SetOrbitDisplayMode(odmAll);
    1: FView.SetOrbitDisplayMode(odmSelected);
  else
    FView.SetOrbitDisplayMode(odmHidden);
  end;
end;

procedure TForm1.ShowSatelliteOrbitsChange(Sender: TObject);
begin
  FView.SetSatelliteOrbitPathsVisible(FShowSatelliteOrbitsCheck.Checked);
end;

procedure TForm1.ShowApsisMarkersChange(Sender: TObject);
begin
  FView.SetApsisMarkersVisible(FShowApsisMarkersCheck.Checked);
end;

procedure TForm1.ObjectTreeChange(Sender: TObject; Node: TTreeNode);
var
  LBodyIndex: Integer;
begin
  if FUpdatingObjectSelection then
    Exit;
  LBodyIndex := BodyIndexFromNode(Node);
  if LBodyIndex < 0 then
  begin
    FSelectedBodyId := 0;
    UpdateCreateSatelliteButton;
    Exit;
  end;

  FSelectedBodyId := FScenario.Bodies[LBodyIndex].Id;
  FView.SelectBodyByIndex(LBodyIndex);
  UpdateCreateSatelliteButton;
  UpdatePropertyPanel;
end;

procedure TForm1.UpdateCreateSatelliteButton;
var
  Body: TScenarioBody;
begin
  FCreateSatelliteButton.Enabled := False;
  if not Assigned(FScenario) or (FSelectedBodyId = 0) then
    Exit;
  Body := FScenario.FindBody(FSelectedBodyId);
  FCreateSatelliteButton.Enabled := Assigned(Body) and
    (Body.Kind = bkPlanet);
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

  FPopupBodyIndex := BodyIndexFromNode(Node);
  if FPopupBodyIndex < 0 then
    Exit;
  FCenterViewMenuItem.Enabled := Assigned(FScenario) and
    (FPopupBodyIndex >= 0) and (FPopupBodyIndex < FScenario.BodyCount);
  FPropertiesMenuItem.Enabled := Assigned(FScenario) and
    (FPopupBodyIndex >= 0) and
    (FPopupBodyIndex < FScenario.BodyCount) and ScenarioMatchesEditorState;
  FDeleteMenuItem.Enabled := Assigned(FScenario) and
    (FPopupBodyIndex >= 0) and
    (FPopupBodyIndex < FScenario.BodyCount) and
    ScenarioMatchesEditorState;
  if Assigned(FScenario) and (FPopupBodyIndex >= 0) and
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

procedure TForm1.DeleteBodyClick(Sender: TObject);
var
  BodyIndex, I, SatelliteCount: Integer;
  BodyId: TBodyId;
  BodyName, PromptText: string;
  Body: TScenarioBody;
begin
  if not Assigned(FScenario) or not ScenarioMatchesEditorState then
    Exit;

  if Sender = FDeleteMenuItem then
    BodyIndex := FPopupBodyIndex
  else
    BodyIndex := FWorkspacePopupBodyIndex;

  if (BodyIndex < 0) or (BodyIndex >= FScenario.BodyCount) then
    Exit;

  Body := FScenario.Bodies[BodyIndex];
  BodyId := Body.Id;
  BodyName := Body.Name;
  SatelliteCount := 0;
  if Body.Kind = bkPlanet then
    for I := 0 to FScenario.BodyCount - 1 do
      if FScenario.Bodies[I].ParentBodyId = BodyId then
        Inc(SatelliteCount);

  if Body.Kind = bkStar then
    PromptText :=
      'Deleting the central star will remove every body from this scenario. Continue?'
  else if SatelliteCount > 0 then
    PromptText := Format(
      'Delete "%s" and its %d natural satellite(s)?',
      [BodyName, SatelliteCount])
  else
    PromptText := Format('Delete "%s"?', [BodyName]);

  if MessageDlg(PromptText, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  // Clear the tree before deleting objects because its nodes retain pointers
  // to TScenarioBody instances owned by the scenario.
  FObjectTree.Items.Clear;
  FSelectedBodyId := 0;
  FPropertyEditMode := False;
  FPropertyEditingBodyId := 0;
  FPopupBodyIndex := -1;
  FWorkspacePopupBodyIndex := -1;

  if not FScenario.DeleteBody(BodyId) then
    Exit;

  RebuildEditorStateFromScenario;
  MarkScenarioModified;
  UpdateCreateSatelliteButton;
  SetStatusMessage('Deleted ' + BodyName);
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
    FHasPendingCatalogEntry := False;
    FView.SetPlacementMode(False);
    FCreatePlanetButton.Caption := 'Create planet';
    FCreateSatelliteButton.Caption := 'Create satellite';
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
     (FScenario.CentralStarId = 0) then
  begin
    FWorkspaceCreateStarMenuItem.Enabled :=
      Assigned(FEditorState) and (FEditorState.BodyCount = 0);
  end;

  if (FWorkspacePopupBodyIndex < 0) and Assigned(FScenario) and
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
  FWorkspaceDeleteMenuItem.Enabled := Assigned(FScenario) and
    (FWorkspacePopupBodyIndex >= 0) and
    (FWorkspacePopupBodyIndex < FScenario.BodyCount) and
    ScenarioMatchesEditorState;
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

procedure TForm1.RebuildEditorStateFromScenario;
var
  NewState: TSystemState;
begin
  NewState := TScenarioInitialStateBuilder.Build(FScenario);
  try
    FreeAndNil(FEditorState);
    FEditorState := NewState;
    NewState := nil;
    FView.UpdateState(FEditorState, nil, 0.0);
    PopulateObjectTree;
  finally
    NewState.Free;
  end;
end;

procedure TForm1.WorkspaceCreateCentralStarClick(Sender: TObject);
var
  Values: array[0..2] of string;
  FormatSettings: TFormatSettings;
  MassSolar, PhysicalRadiusAU: Double;
begin
  if not Assigned(FScenario) or (FScenario.CentralStarId <> 0) then
    Exit;

  Values[0] := 'Sun';
  Values[1] := '1.0';
  Values[2] := '695700';
  if FHasPendingCatalogEntry and
     (FPendingCatalogEntry.Kind = bkStar) then
  begin
    Values[0] := FPendingCatalogEntry.Name;
    Values[1] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.MassSolar, TFormatSettings.Invariant);
    Values[2] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.RadiusKm, TFormatSettings.Invariant);
  end;
  if not InputQuery('Create central star',
    ['Name', 'Mass (solar masses)', 'Physical radius (km)'], Values) then
    Exit;

  FormatSettings := TFormatSettings.Invariant;
  if not TryStrToFloat(Trim(Values[1]), MassSolar, FormatSettings) or
     not TryStrToFloat(Trim(Values[2]), PhysicalRadiusAU, FormatSettings) or
     IsNan(MassSolar) or IsInfinite(MassSolar) or
     IsNan(PhysicalRadiusAU) or IsInfinite(PhysicalRadiusAU) or
     (MassSolar <= 0.0) or (PhysicalRadiusAU <= 0.0) then
  begin
    MessageDlg('Mass and physical radius must be positive finite numbers. Use a dot as the decimal separator.',
      mtError, [mbOK], 0);
    Exit;
  end;

  PhysicalRadiusAU := PhysicalRadiusAU / KilometersPerAU;
  try
    FScenario.AddCentralStar(Trim(Values[0]), MassSolar, PhysicalRadiusAU);
    RebuildEditorStateFromScenario;
    FCreatePlanetButton.Enabled := True;
    MarkScenarioModified;
    SetStatusMessage('Central star created');
  except
    on E: Exception do
      MessageDlg('The central star could not be created.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
end;

procedure TForm1.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (FCreatePlanetMode or FCreateSatelliteMode) then
  begin
    FCreatePlanetMode := False;
    FCreateSatelliteMode := False;
    FSatelliteParentIndex := -1;
    FView.SetPlacementMode(False);
    FCreatePlanetButton.Caption := 'Create planet';
    FCreateSatelliteButton.Caption := 'Create satellite';
    SetStatusMessage('Object placement cancelled');
    Key := 0;
  end;
end;

function TForm1.ShowBodyCreationDialog(const ATitle, ADistancePrompt: string;
  var AValues: array of string): Boolean;
const
  Prompts: array[0..6] of string = (
    'Name', 'Mass (Earth masses)', 'Physical radius (km)',
    '', 'Eccentricity (0 to less than 1)', 'Inclination (degrees)',
    'Argument of periapsis (degrees)');
var
  Dialog: TForm;
  Labels: array[0..6] of TLabel;
  Edits: array[0..6] of TEdit;
  OkButton, CancelButton: TButton;
  I: Integer;
begin
  Result := False;
  if Length(AValues) < 7 then
    Exit;

  Dialog := TForm.Create(Self);
  try
    Dialog.BorderStyle := bsDialog;
    Dialog.Position := poOwnerFormCenter;
    Dialog.Caption := ATitle;
    Dialog.ClientWidth := 470;
    Dialog.ClientHeight := 330;
    Dialog.Font.Name := 'Segoe UI';
    Dialog.Font.Size := 9;

    for I := 0 to 6 do
    begin
      Labels[I] := TLabel.Create(Dialog);
      Labels[I].Parent := Dialog;
      Labels[I].SetBounds(12, 14 + I * 38, 210, 22);
      if I = 3 then
        Labels[I].Caption := ADistancePrompt
      else
        Labels[I].Caption := Prompts[I];

      Edits[I] := TEdit.Create(Dialog);
      Edits[I].Parent := Dialog;
      Edits[I].SetBounds(228, 10 + I * 38, 228, 26);
      Edits[I].Text := AValues[I];
    end;

    OkButton := TButton.Create(Dialog);
    OkButton.Parent := Dialog;
    OkButton.SetBounds(270, 284, 88, 30);
    OkButton.Caption := 'OK';
    OkButton.ModalResult := mrOk;
    OkButton.Default := True;

    CancelButton := TButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(366, 284, 88, 30);
    CancelButton.Caption := 'Cancel';
    CancelButton.ModalResult := mrCancel;
    CancelButton.Cancel := True;

    Dialog.ActiveControl := Edits[0];
    if Dialog.ShowModal = mrOk then
    begin
      for I := 0 to 6 do
        AValues[I] := Edits[I].Text;
      Result := True;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TForm1.WorkspaceCreatePlanetClick(Sender: TObject);
begin
  if FCreatePlanetMode then
  begin
    FHasPendingCatalogEntry := False;
    FCreatePlanetMode := False;
    FView.SetPlacementMode(False);
    FCreatePlanetButton.Caption := 'Create planet';
    SetStatusMessage('Planet placement cancelled');
    Exit;
  end;
  if not Assigned(FScenario) or (FScenario.CentralStarId = 0) then
    Exit;
  FCreateSatelliteMode := False;
  FCreatePlanetMode := True;
  FView.SetPlacementMode(True);
  FCreatePlanetButton.Caption := 'Cancel placement';
  SetStatusMessage('Move the pointer and click to place the planet; Esc cancels');
end;

procedure TForm1.WorkspaceClicked(Sender: TObject; AWorldX, AWorldY: Double);
begin
  if FCreateSatelliteMode then
  begin
    FCreateSatelliteMode := False;
    FView.SetPlacementMode(False);
    FView.SetHillRadiusOverlay(FSatelliteParentIndex,
      CalculateParentHillRadiusAU(FSatelliteParentIndex));
    FCreateSatelliteButton.Caption := 'Create satellite';
    CreateSatelliteAt(AWorldX, AWorldY);
    FHasPendingCatalogEntry := False;
    FView.SetHillRadiusOverlay(-1, 0.0);
    Exit;
  end;
  if not FCreatePlanetMode then
    Exit;
  FCreatePlanetMode := False;
  FView.SetPlacementMode(False);
  FCreatePlanetButton.Caption := 'Create planet';
  CreatePlanetAt(AWorldX, AWorldY);
  FHasPendingCatalogEntry := False;
end;

procedure TForm1.CreatePlanetAt(const AWorldX, AWorldY: Double);
var
  Values: array[0..6] of string;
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
  ErrorText, DialogTitle: string;
begin
  if not Assigned(FScenario) or (FScenario.CentralStarId = 0) then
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
  Values[1] := '1.0';
  Values[2] := '6371';
  Values[3] := DoubleToStringRoundTrip(ClickDistanceAU, FS);
  Values[4] := '0.0167';
  Values[5] := '0.0';
  Values[6] := '0.0';
  if FHasPendingCatalogEntry then
  begin
    Values[0] := FPendingCatalogEntry.Name;
    Values[1] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.MassSolar / SolarMassPerEarthMass, FS);
    Values[2] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.RadiusKm, FS);
    Values[4] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.Eccentricity, FS);
    Values[5] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.InclinationDeg, FS);
    Values[6] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.ArgumentPeriapsisDeg, FS);
    TrueAnomalyRad := ArcTan2(DeltaY, DeltaX) -
      DegToRad(FPendingCatalogEntry.ArgumentPeriapsisDeg);
    if FPendingCatalogEntry.HasOrbit then
      Values[3] := DoubleToStringRoundTrip(
        FPendingCatalogEntry.SemiMajorAxisAU *
        (1.0 - Sqr(FPendingCatalogEntry.Eccentricity)) /
        (1.0 + FPendingCatalogEntry.Eccentricity * Cos(TrueAnomalyRad)), FS);
  end;
  if FHasPendingCatalogEntry then
    DialogTitle := 'Add ' + FPendingCatalogEntry.Name
  else
    DialogTitle := 'Create planet';
  if not ShowBodyCreationDialog(DialogTitle,
    'Initial distance from star (AU)', Values) then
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

  MassSolar := MassSolar * SolarMassPerEarthMass;
  PhysicalRadiusAU := PhysicalRadiusAU / KilometersPerAU;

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
    if FHasPendingCatalogEntry then
      Body := Candidate.AddBody(Trim(Values[0]),
        FPendingCatalogEntry.Kind, MassSolar, PhysicalRadiusAU)
    else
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
      RebuildEditorStateFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      MarkScenarioModified;
      if FHasPendingCatalogEntry then
        SetStatusMessage('Object created: ' + Body.Name)
      else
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

function TForm1.CalculateParentHillRadiusAU(
  const AParentIndex: Integer): Double;
var
  CentralStarIndex, I: Integer;
  ParentElements: TOrbitalElements;
  ParentPeriapsisAU, ParentMassSolar, CentralStarMassSolar: Double;
begin
  Result := 0.0;
  if not Assigned(FEditorState) or not Assigned(FScenario) or
     (AParentIndex < 0) or (AParentIndex >= FEditorState.BodyCount) then
    Exit;

  CentralStarIndex := -1;
  for I := 0 to FScenario.BodyCount - 1 do
    if FScenario.Bodies[I].Kind = bkStar then
    begin
      CentralStarIndex := I;
      Break;
    end;
  if CentralStarIndex < 0 then
    Exit;

  ParentMassSolar := FEditorState.MassSolar[AParentIndex];
  CentralStarMassSolar := FEditorState.MassSolar[CentralStarIndex];
  if (ParentMassSolar <= 0.0) or (CentralStarMassSolar <= 0.0) then
    Exit;

  ParentElements := TOrbitalElementsCalculator.Calculate(
    FEditorState, CentralStarIndex, AParentIndex);
  if (ParentElements.Regime <> ortElliptic) or
     not ParentElements.HasSemiMajorAxis then
    Exit;

  ParentPeriapsisAU := ParentElements.PeriapsisDistanceAU;
  if ParentPeriapsisAU <= 0.0 then
    Exit;

  Result := ParentPeriapsisAU *
    Power(ParentMassSolar / (3.0 * CentralStarMassSolar), 1.0 / 3.0);
  if IsNan(Result) or IsInfinite(Result) or (Result <= 0.0) then
    Result := 0.0;
end;

procedure TForm1.WorkspaceCreateSatelliteClick(Sender: TObject);
var
  HillRadiusAU: Double;
  I: Integer;
begin
  if FCreateSatelliteMode then
  begin
    FHasPendingCatalogEntry := False;
    FCreateSatelliteMode := False;
    FSatelliteParentIndex := -1;
    FView.SetPlacementMode(False);
    FCreateSatelliteButton.Caption := 'Create satellite';
    SetStatusMessage('Satellite placement cancelled');
    Exit;
  end;
  if not Assigned(FScenario) or (FSelectedBodyId = 0) then
    Exit;
  FSatelliteParentIndex := -1;
  for I := 0 to FScenario.BodyCount - 1 do
    if FScenario.Bodies[I].Id = FSelectedBodyId then
    begin
      FSatelliteParentIndex := I;
      Break;
    end;
  if (FSatelliteParentIndex < 0) or
     (FScenario.Bodies[FSatelliteParentIndex].Kind <> bkPlanet) then
    Exit;
  FCreatePlanetMode := False;
  FCreateSatelliteMode := True;
  HillRadiusAU := CalculateParentHillRadiusAU(FSatelliteParentIndex);
  FView.SetHillRadiusOverlay(FSatelliteParentIndex, HillRadiusAU);
  FView.SetPlacementMode(True);
  FCreateSatelliteButton.Caption := 'Cancel placement';
  SetStatusMessage('Move the pointer and click to place the satellite; Esc cancels');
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
    BasicValues[1] := DoubleToStringRoundTrip(FScenario.Bodies[BodyIndex].MassSolar, FS);
    BasicValues[2] := DoubleToStringRoundTrip(
      FScenario.Bodies[BodyIndex].PhysicalRadiusAU * KilometersPerAU, FS);
    BasicPrompts[0] := 'Name';
    BasicPrompts[1] := 'Mass (solar masses)';
    BasicPrompts[2] := 'Physical radius (km)';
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
    PhysicalRadiusAU := PhysicalRadiusAU / KilometersPerAU;
  end
  else
  begin
    Body := FScenario.Bodies[BodyIndex];
    Orbit := Body.Orbit;
    Values[0] := Body.Name;
    Values[1] := DoubleToStringRoundTrip(Body.MassSolar / SolarMassPerEarthMass, FS);
    Values[2] := DoubleToStringRoundTrip(Body.PhysicalRadiusAU * KilometersPerAU, FS);
    if Orbit.Mode = somKeplerianElements then
      ModeValue := 0
    else
      ModeValue := 1;
    Values[3] := IntToStr(ModeValue);
    Values[4] := IntToStr(Ord(Orbit.SizeMode));
    Values[5] := DoubleToStringRoundTrip(Orbit.SemiMajorAxisAU * IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0), FS);
    Values[6] := DoubleToStringRoundTrip(Orbit.PeriodDays, FS);
    Values[7] := DoubleToStringRoundTrip(Orbit.PeriapsisAU * IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0), FS);
    Values[8] := DoubleToStringRoundTrip(Orbit.ApoapsisAU * IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0), FS);
    Values[9] := DoubleToStringRoundTrip(Orbit.Eccentricity, FS);
    Values[10] := DoubleToStringRoundTrip(RadToDeg(Orbit.InclinationRad), FS);
    Values[11] := DoubleToStringRoundTrip(RadToDeg(Orbit.ArgumentPeriapsisRad), FS);
    Values[12] := DoubleToStringRoundTrip(RadToDeg(Orbit.TrueAnomalyRad), FS);
    Values[13] := DoubleToStringRoundTrip(Orbit.InitialRadiusAU * IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0), FS);
    Values[14] := DoubleToStringRoundTrip(Orbit.InitialSpeedAUPerDay, FS);
    Values[15] := DoubleToStringRoundTrip(Orbit.DirectionAngleDeg, FS);
    if Orbit.Prograde then
      Values[16] := '1'
    else
      Values[16] := '0';

    Prompts[0] := 'Name';
    Prompts[1] := 'Mass (Earth masses)';
    Prompts[2] := 'Physical radius (km)';
    Prompts[3] := 'Orbit definition';
    Prompts[4] := 'Define orbit size by';
    if Body.Kind = bkNaturalSatellite then
      Prompts[5] := 'Semi-major axis (million km; negative for hyperbolic)'
    else
      Prompts[5] := 'Semi-major axis (AU; negative for hyperbolic)';
    Prompts[6] := 'Orbital period (days; elliptic only)';
    if Body.Kind = bkNaturalSatellite then
      Prompts[7] := 'Periapsis distance (million km)'
    else
      Prompts[7] := 'Periapsis distance (AU)';
    if Body.Kind = bkNaturalSatellite then
      Prompts[8] := 'Apoapsis distance (million km; elliptic only)'
    else
      Prompts[8] := 'Apoapsis distance (AU; elliptic only)';
    Prompts[9] := 'Eccentricity (e >= 0; e <> 1 for semi-major axis)';
    Prompts[10] := 'Inclination (degrees, 0..180)';
    Prompts[11] := 'Argument of periapsis (degrees)';
    Prompts[12] := 'True anomaly (degrees)';
    if Body.Kind = bkNaturalSatellite then
      Prompts[13] := 'Initial radius from parent (million km)'
    else
      Prompts[13] := 'Initial radius from star (AU)';
    Prompts[14] := 'Initial speed (AU/day)';
    Prompts[15] := 'Direction angle (degrees: 0 outward, 90 tangential, 180 inward)';
    Prompts[16] := 'Orbital direction';
    if not TBodyPropertiesDialog.Execute(Self, Values, Prompts) then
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

    MassSolar := MassSolar * SolarMassPerEarthMass;
    PhysicalRadiusAU := PhysicalRadiusAU / KilometersPerAU;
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
            Orbit.SemiMajorAxisAU := SemiMajorAxisAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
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
            Orbit.PeriapsisAU := PeriapsisAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
        osmApoapsis:
          if not TryStrToFloat(Trim(Values[8]), ApoapsisAU, FS) or
             IsNan(ApoapsisAU) or IsInfinite(ApoapsisAU) then
          begin
            MessageDlg('Enter a finite apoapsis distance.', mtError, [mbOK], 0);
            Exit;
          end
          else
            Orbit.ApoapsisAU := ApoapsisAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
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
            Orbit.PeriapsisAU := PeriapsisAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
            Orbit.ApoapsisAU := ApoapsisAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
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
      Orbit.InitialRadiusAU := InitialRadiusAU / IfThen(Body.Kind = bkNaturalSatellite, AUInMillionKilometers, 1.0);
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
      RebuildEditorStateFromScenario;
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
  ErrorText, DialogTitle: string;
begin
  if not Assigned(FScenario) or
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
  Values[1] := '0.0123';
  Values[2] := '1737.4';
  Values[3] := DoubleToStringRoundTrip(ClickDistanceAU * AUInMillionKilometers, FS);
  Values[4] := '0.0549';
  Values[5] := '5.145';
  Values[6] := '0.0';
  if FHasPendingCatalogEntry and
     (FPendingCatalogEntry.Kind = bkNaturalSatellite) then
  begin
    Values[0] := FPendingCatalogEntry.Name;
    Values[1] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.MassSolar / SolarMassPerEarthMass, FS);
    Values[2] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.RadiusKm, FS);
    Values[4] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.Eccentricity, FS);
    Values[5] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.InclinationDeg, FS);
    Values[6] := DoubleToStringRoundTrip(
      FPendingCatalogEntry.ArgumentPeriapsisDeg, FS);
    TrueAnomalyRad := ArcTan2(DeltaY, DeltaX) -
      DegToRad(FPendingCatalogEntry.ArgumentPeriapsisDeg);
    if FPendingCatalogEntry.HasOrbit then
      Values[3] := DoubleToStringRoundTrip(
        FPendingCatalogEntry.SemiMajorAxisAU *
        (1.0 - Sqr(FPendingCatalogEntry.Eccentricity)) /
        (1.0 + FPendingCatalogEntry.Eccentricity * Cos(TrueAnomalyRad)) *
        AUInMillionKilometers, FS);
  end;
  if FHasPendingCatalogEntry then
    DialogTitle := 'Add ' + FPendingCatalogEntry.Name
  else
    DialogTitle := 'Create natural satellite';
  if not ShowBodyCreationDialog(DialogTitle,
    'Initial distance from planet (million km)', Values) then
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

  InitialDistanceAU := InitialDistanceAU / AUInMillionKilometers;
  MassSolar := MassSolar * SolarMassPerEarthMass;
  PhysicalRadiusAU := PhysicalRadiusAU / KilometersPerAU;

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
        'The satellite apoapsis (%.6g million km) exceeds half the estimated Hill radius of the parent planet (%.6g million km). ' +
        'The orbit may be unstable under the star''s perturbations. Create it anyway?',
        [SatelliteApoapsisAU * AUInMillionKilometers,
         HillRadiusAU * AUInMillionKilometers]),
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
      RebuildEditorStateFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      FSatelliteParentIndex := -1;
      UpdateCreateSatelliteButton;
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
  if not Assigned(FObjectTree) or not Assigned(FScenario) or
     (ABodyIndex < 0) or (ABodyIndex >= FScenario.BodyCount) then
    Exit;
  FSelectedBodyId := FScenario.Bodies[ABodyIndex].Id;

  FUpdatingObjectSelection := True;
  try
    Node := FObjectTree.Items.GetFirstNode;
    while Node <> nil do
    begin
      if BodyIndexFromNode(Node) = ABodyIndex then
      begin
        FObjectTree.Selected := Node;
        Break;
      end;
      Node := Node.GetNext;
    end;
  finally
    FUpdatingObjectSelection := False;
  end;
  UpdateCreateSatelliteButton;
  UpdatePropertyPanel;
end;

procedure TForm1.AddPropertySection(const ACaption: string;
  var ATop: Integer);
var
  LabelControl: TLabel;
begin
  LabelControl := TLabel.Create(FPropertyScrollBox);
  LabelControl.Parent := FPropertyScrollBox;
  LabelControl.SetBounds(10, ATop, FPropertyScrollBox.ClientWidth - 24, 24);
  LabelControl.Anchors := [akLeft, akTop, akRight];
  LabelControl.Caption := ACaption;
  LabelControl.Font.Style := [fsBold];
  Inc(ATop, 28);
end;

procedure TForm1.AddPropertyValue(const ACaption, AValue: string;
  var ATop: Integer);
var
  LabelControl: TLabel;
begin
  LabelControl := TLabel.Create(FPropertyScrollBox);
  LabelControl.Parent := FPropertyScrollBox;
  LabelControl.SetBounds(10, ATop, FPropertyScrollBox.ClientWidth - 24, 38);
  LabelControl.Anchors := [akLeft, akTop, akRight];
  LabelControl.AutoSize := False;
  LabelControl.WordWrap := True;
  LabelControl.Caption := ACaption + ': ' + AValue;
  Inc(ATop, 40);
end;

procedure TForm1.UpdatePropertyPanel;
var
  Body, ParentBody: TScenarioBody;
  Elements: TOrbitalElements;
  FS: TFormatSettings;
  I, ParentIndex, BodyIndex: Integer;
  EditButton, ApplyButton, CancelButton: TButton;
  EditLabel: TLabel;
  TopPosition: Integer;
  DistanceUnit: string;

  function NumberText(const AValue: Double): string;
  begin
    Result := FormatFloat('0.###############', AValue, FS);
  end;

  function BodyKindText(const AKind: TBodyKind): string;
  begin
    case AKind of
      bkStar: Result := 'Central star';
      bkPlanet: Result := 'Planet';
      bkNaturalSatellite: Result := 'Natural satellite';
    else
      Result := 'Small body';
    end;
  end;

begin
  if not Assigned(FPropertyScrollBox) then
    Exit;

  if FPropertyEditMode and Assigned(FPropertyNameEdit) and
     Assigned(FPropertyMassEdit) and Assigned(FPropertyRadiusEdit) then
    Exit;

  FPropertyNameEdit := nil;
  FPropertyMassEdit := nil;
  FPropertyRadiusEdit := nil;
  while FPropertyScrollBox.ControlCount > 0 do
    FPropertyScrollBox.Controls[0].Free;

  TopPosition := 10;
  FS := TFormatSettings.Invariant;
  Body := nil;
  if Assigned(FScenario) then
  begin
    if FPropertyEditMode and (FPropertyEditingBodyId <> 0) then
      Body := FScenario.FindBody(FPropertyEditingBodyId)
    else if FSelectedBodyId <> 0 then
      Body := FScenario.FindBody(FSelectedBodyId);
  end;

  if Body = nil then
  begin
    AddPropertySection('Object properties', TopPosition);
    AddPropertyValue('Selection', 'Select an object in the tree or workspace.',
      TopPosition);
    Exit;
  end;

  AddPropertySection('General', TopPosition);
  if FPropertyEditMode and (Body.Id = FPropertyEditingBodyId) then
  begin
    EditLabel := TLabel.Create(FPropertyScrollBox);
    EditLabel.Parent := FPropertyScrollBox;
    EditLabel.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 18);
    EditLabel.Caption := 'Name';
    Inc(TopPosition, 20);
    FPropertyNameEdit := TEdit.Create(FPropertyScrollBox);
    FPropertyNameEdit.Parent := FPropertyScrollBox;
    FPropertyNameEdit.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 26);
    FPropertyNameEdit.Anchors := [akLeft, akTop, akRight];
    FPropertyNameEdit.Text := Body.Name;
    Inc(TopPosition, 34);

    EditLabel := TLabel.Create(FPropertyScrollBox);
    EditLabel.Parent := FPropertyScrollBox;
    EditLabel.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 18);
    if Body.Kind = bkStar then
      EditLabel.Caption := 'Mass (solar masses)'
    else
      EditLabel.Caption := 'Mass (Earth masses)';
    Inc(TopPosition, 20);
    FPropertyMassEdit := TEdit.Create(FPropertyScrollBox);
    FPropertyMassEdit.Parent := FPropertyScrollBox;
    FPropertyMassEdit.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 26);
    FPropertyMassEdit.Anchors := [akLeft, akTop, akRight];
    if Body.Kind = bkStar then
      FPropertyMassEdit.Text := DoubleToStringRoundTrip(Body.MassSolar, FS)
    else
      FPropertyMassEdit.Text := DoubleToStringRoundTrip(
        Body.MassSolar / SolarMassPerEarthMass, FS);
    Inc(TopPosition, 34);

    EditLabel := TLabel.Create(FPropertyScrollBox);
    EditLabel.Parent := FPropertyScrollBox;
    EditLabel.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 18);
    EditLabel.Caption := 'Physical radius (km)';
    Inc(TopPosition, 20);
    FPropertyRadiusEdit := TEdit.Create(FPropertyScrollBox);
    FPropertyRadiusEdit.Parent := FPropertyScrollBox;
    FPropertyRadiusEdit.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 26);
    FPropertyRadiusEdit.Anchors := [akLeft, akTop, akRight];
    FPropertyRadiusEdit.Text := DoubleToStringRoundTrip(
      Body.PhysicalRadiusAU * KilometersPerAU, FS);
    Inc(TopPosition, 34);

    ApplyButton := TButton.Create(FPropertyScrollBox);
    ApplyButton.Parent := FPropertyScrollBox;
    ApplyButton.SetBounds(10, TopPosition, 100, 28);
    ApplyButton.Caption := 'Apply';
    ApplyButton.OnClick := PropertyApplyClick;
    CancelButton := TButton.Create(FPropertyScrollBox);
    CancelButton.Parent := FPropertyScrollBox;
    CancelButton.SetBounds(118, TopPosition, 100, 28);
    CancelButton.Caption := 'Cancel';
    CancelButton.OnClick := PropertyCancelClick;
    Inc(TopPosition, 38);
  end
  else
  begin
    AddPropertyValue('Name', Body.Name, TopPosition);
    AddPropertyValue('Type', BodyKindText(Body.Kind), TopPosition);

    if Body.Kind = bkStar then
      AddPropertyValue('Mass', NumberText(Body.MassSolar) + ' solar masses',
        TopPosition)
    else
      AddPropertyValue('Mass',
        NumberText(Body.MassSolar / SolarMassPerEarthMass) + ' Earth masses',
        TopPosition);

    AddPropertyValue('Physical radius',
      NumberText(Body.PhysicalRadiusAU * KilometersPerAU) + ' km',
      TopPosition);

    EditButton := TButton.Create(FPropertyScrollBox);
    EditButton.Parent := FPropertyScrollBox;
    EditButton.SetBounds(10, TopPosition, FPropertyScrollBox.ClientWidth - 24, 28);
    EditButton.Anchors := [akLeft, akTop, akRight];
    EditButton.Caption := 'Edit properties';
    EditButton.OnClick := PropertyEditClick;
    Inc(TopPosition, 38);
  end;

  if Body.Kind <> bkStar then
  begin
    if Body.Kind = bkNaturalSatellite then
    begin
      ParentBody := FScenario.FindBody(Body.ParentBodyId);
      if ParentBody <> nil then
        AddPropertyValue('Parent', ParentBody.Name, TopPosition);
    end
    else
    begin
      ParentBody := FScenario.FindBody(FScenario.CentralStarId);
      if ParentBody <> nil then
        AddPropertyValue('Central body', ParentBody.Name, TopPosition);
      if Body.GroupId <> 0 then
      begin
        ParentBody := nil;
        for I := 0 to FScenario.GroupCount - 1 do
          if FScenario.Groups[I].Id = Body.GroupId then
          begin
            AddPropertyValue('Group', FScenario.Groups[I].Name, TopPosition);
            Break;
          end;
      end;
    end;

    AddPropertySection('Current osculating orbit', TopPosition);
    ParentIndex := -1;
    if Body.Kind = bkNaturalSatellite then
    begin
      for I := 0 to FScenario.BodyCount - 1 do
        if FScenario.Bodies[I].Id = Body.ParentBodyId then
        begin
          ParentIndex := I;
          Break;
        end;
      DistanceUnit := 'million km';
    end
    else
    begin
      for I := 0 to FScenario.BodyCount - 1 do
        if FScenario.Bodies[I].Id = FScenario.CentralStarId then
        begin
          ParentIndex := I;
          Break;
        end;
      DistanceUnit := 'AU';
    end;

    BodyIndex := -1;
    for I := 0 to FScenario.BodyCount - 1 do
      if FScenario.Bodies[I].Id = Body.Id then
      begin
        BodyIndex := I;
        Break;
      end;

    if Assigned(FEditorState) and
       (FEditorState.BodyCount = FScenario.BodyCount) and
       (ParentIndex >= 0) and (BodyIndex >= 0) then
    begin
      try
        Elements := TOrbitalElementsCalculator.Calculate(
          FEditorState, ParentIndex, BodyIndex);
        case Elements.Regime of
          ortElliptic: AddPropertyValue('Regime', 'Elliptic', TopPosition);
          ortParabolic: AddPropertyValue('Regime', 'Parabolic', TopPosition);
          ortHyperbolic: AddPropertyValue('Regime', 'Hyperbolic', TopPosition);
        end;
        if Elements.HasSemiMajorAxis then
          AddPropertyValue('Semi-major axis',
            NumberText(Elements.SemiMajorAxisAU *
              IfThen(Body.Kind = bkNaturalSatellite,
                AUInMillionKilometers, 1.0)) + ' ' + DistanceUnit,
            TopPosition);
        AddPropertyValue('Eccentricity',
          NumberText(Elements.Eccentricity), TopPosition);
        AddPropertyValue('Inclination',
          NumberText(RadToDeg(Elements.InclinationRad)) + ' deg',
          TopPosition);
        AddPropertyValue('Periapsis',
          NumberText(Elements.PeriapsisDistanceAU *
            IfThen(Body.Kind = bkNaturalSatellite,
              AUInMillionKilometers, 1.0)) + ' ' + DistanceUnit,
          TopPosition);
        if Elements.HasApoapsis then
          AddPropertyValue('Apoapsis',
            NumberText(Elements.ApoapsisDistanceAU *
              IfThen(Body.Kind = bkNaturalSatellite,
                AUInMillionKilometers, 1.0)) + ' ' + DistanceUnit,
            TopPosition);
        if Elements.HasPeriod then
          AddPropertyValue('Orbital period',
            NumberText(Elements.PeriodDays) + ' days', TopPosition);
      except
        on E: Exception do
          AddPropertyValue('Orbit', 'Unavailable: ' + E.Message,
            TopPosition);
      end;
    end
    else
      AddPropertyValue('Orbit', 'Initial state is not available.',
        TopPosition);
  end;
end;

procedure TForm1.PropertyEditClick(Sender: TObject);
var
  Body: TScenarioBody;
begin
  if not Assigned(FScenario) or (FSelectedBodyId = 0) then
    Exit;
  Body := FScenario.FindBody(FSelectedBodyId);
  if Body = nil then
    Exit;
  FPropertyEditingBodyId := Body.Id;
  FPropertyEditMode := True;
  UpdatePropertyPanel;
  if Assigned(FPropertyNameEdit) then
    ActiveControl := FPropertyNameEdit;
end;

procedure TForm1.PropertyCancelClick(Sender: TObject);
begin
  FPropertyEditMode := False;
  FPropertyEditingBodyId := 0;
  UpdatePropertyPanel;
end;

procedure TForm1.PropertyApplyClick(Sender: TObject);
var
  Candidate, PreviousScenario: TScenario;
  Body: TScenarioBody;
  BodyId: TBodyId;
  FS: TFormatSettings;
  MassValue, RadiusKm: Double;
  ErrorText: string;
begin
  if not Assigned(FScenario) or not FPropertyEditMode or
     (FPropertyEditingBodyId = 0) or
     not Assigned(FPropertyNameEdit) or
     not Assigned(FPropertyMassEdit) or
     not Assigned(FPropertyRadiusEdit) then
    Exit;

  BodyId := FPropertyEditingBodyId;
  FS := TFormatSettings.Invariant;
  if (Trim(FPropertyNameEdit.Text) = '') or
     not TryStrToFloat(Trim(FPropertyMassEdit.Text), MassValue, FS) or
     not TryStrToFloat(Trim(FPropertyRadiusEdit.Text), RadiusKm, FS) or
     IsNan(MassValue) or IsInfinite(MassValue) or
     IsNan(RadiusKm) or IsInfinite(RadiusKm) or
     (MassValue <= 0.0) or (RadiusKm <= 0.0) then
  begin
    MessageDlg(
      'Enter a non-empty name and positive finite mass and physical radius. Use a dot as the decimal separator.',
      mtError, [mbOK], 0);
    Exit;
  end;

  Candidate := nil;
  try
    Candidate := TScenario.FromJSON(FScenario.ToJSON);
    Body := Candidate.FindBody(BodyId);
    if Body = nil then
      raise EInvalidOperation.Create('The selected object no longer exists.');

    Body.Name := Trim(FPropertyNameEdit.Text);
    if Body.Kind = bkStar then
      Body.MassSolar := MassValue
    else
      Body.MassSolar := MassValue * SolarMassPerEarthMass;
    Body.PhysicalRadiusAU := RadiusKm / KilometersPerAU;

    if not Candidate.Validate(ErrorText) then
      raise EArgumentException.Create(ErrorText);

    PreviousScenario := FScenario;
    FScenario := Candidate;
    FPropertyEditMode := False;
    FPropertyEditingBodyId := 0;
    try
      RebuildEditorStateFromScenario;
      Candidate := nil;
      PreviousScenario.Free;
      MarkScenarioModified;
      SetStatusMessage('Object properties updated');
    except
      FScenario := PreviousScenario;
      FPropertyEditMode := True;
      FPropertyEditingBodyId := BodyId;
      raise;
    end;
  except
    on E: Exception do
      MessageDlg('Object properties could not be updated.' + sLineBreak +
        E.Message, mtError, [mbOK], 0);
  end;
  Candidate.Free;
end;

function TForm1.ScenarioViewSettingsFileName(
  const AScenarioFileName: string): string;
begin
  if AScenarioFileName = '' then
    Exit('');
  Result := ChangeFileExt(AScenarioFileName, '.view.json');
end;

function TForm1.SaveScenarioViewSettings(
  const AScenarioFileName: string): Boolean;
var
  Settings: TSystemViewSettings;
  Root: TJSONObject;
  Bodies: TJSONArray;
  BodyObject: TJSONObject;
  I: Integer;
  FileName: string;
begin
  Result := False;
  FileName := ScenarioViewSettingsFileName(AScenarioFileName);
  if (FileName = '') or not Assigned(FView) then
    Exit;

  Root := TJSONObject.Create;
  try
    try
      FView.CaptureSettings(Settings);
      Root.AddPair('Version', TJSONNumber.Create(1));
      Root.AddPair('CameraX', TJSONNumber.Create(Settings.CameraX));
      Root.AddPair('CameraY', TJSONNumber.Create(Settings.CameraY));
      Root.AddPair('Zoom', TJSONNumber.Create(Settings.Zoom));
      Root.AddPair('ReferenceBodyId',
        TJSONString.Create(UIntToStr(Settings.ReferenceBodyId)));
      Root.AddPair('OrbitDisplayMode',
        TJSONNumber.Create(Ord(Settings.OrbitDisplayMode)));
      Root.AddPair('ShowSatelliteOrbitPaths',
        TJSONBool.Create(Settings.ShowSatelliteOrbitPaths));
      Root.AddPair('ShowApsisMarkers',
        TJSONBool.Create(Settings.ShowApsisMarkers));

      Bodies := TJSONArray.Create;
      for I := 0 to High(Settings.BodyVisibility) do
      begin
        BodyObject := TJSONObject.Create;
        BodyObject.AddPair('BodyId',
          TJSONString.Create(UIntToStr(Settings.BodyVisibility[I].BodyId)));
        BodyObject.AddPair('Visible',
          TJSONBool.Create(Settings.BodyVisibility[I].Visible));
        Bodies.AddElement(BodyObject);
      end;
      Root.AddPair('BodyVisibility', Bodies);

      TFile.WriteAllText(FileName, Root.ToJSON, TEncoding.UTF8);
      Result := True;
    except
      Result := False;
    end;
  finally
    Root.Free;
  end;
end;

procedure TForm1.LoadScenarioViewSettings(
  const AScenarioFileName: string);
var
  FileName: string;
  Root: TJSONObject;
  JsonValue: TJSONValue;
  Bodies: TJSONArray;
  BodyObject: TJSONObject;
  Settings: TSystemViewSettings;
  FS: TFormatSettings;
  NumberValue: Double;
  IntValue: Integer;
  I: Integer;
  BodyIdText: string;
begin
  FileName := ScenarioViewSettingsFileName(AScenarioFileName);
  if (FileName = '') or not FileExists(FileName) or
     not Assigned(FView) then
    Exit;

  Root := nil;
  try
    JsonValue := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(FileName, TEncoding.UTF8));
    if not (JsonValue is TJSONObject) then
    begin
      JsonValue.Free;
      raise EConvertError.Create('Invalid view settings document.');
    end;
    Root := TJSONObject(JsonValue);

    FS := TFormatSettings.Invariant;
    FView.CaptureSettings(Settings);

    JsonValue := Root.Values['Version'];
    if (JsonValue = nil) or (StrToIntDef(JsonValue.Value, 0) <> 1) then
      raise EConvertError.Create('Unsupported view settings version.');

    JsonValue := Root.Values['CameraX'];
    if (JsonValue <> nil) and TryStrToFloat(JsonValue.Value, NumberValue, FS) then
      Settings.CameraX := NumberValue;
    JsonValue := Root.Values['CameraY'];
    if (JsonValue <> nil) and TryStrToFloat(JsonValue.Value, NumberValue, FS) then
      Settings.CameraY := NumberValue;
    JsonValue := Root.Values['Zoom'];
    if (JsonValue <> nil) and TryStrToFloat(JsonValue.Value, NumberValue, FS) then
      Settings.Zoom := NumberValue;

    JsonValue := Root.Values['ReferenceBodyId'];
    if JsonValue <> nil then
      Settings.ReferenceBodyId := StrToUInt64(JsonValue.Value);

    JsonValue := Root.Values['OrbitDisplayMode'];
    if (JsonValue <> nil) and TryStrToInt(JsonValue.Value, IntValue) and
       (IntValue >= Ord(Low(TOrbitDisplayMode))) and
       (IntValue <= Ord(High(TOrbitDisplayMode))) then
      Settings.OrbitDisplayMode := TOrbitDisplayMode(IntValue);

    JsonValue := Root.Values['ShowSatelliteOrbitPaths'];
    if JsonValue <> nil then
      Settings.ShowSatelliteOrbitPaths := SameText(JsonValue.Value, 'true');
    JsonValue := Root.Values['ShowApsisMarkers'];
    if JsonValue <> nil then
      Settings.ShowApsisMarkers := SameText(JsonValue.Value, 'true');

    Bodies := Root.Values['BodyVisibility'] as TJSONArray;
    SetLength(Settings.BodyVisibility, 0);
    if Assigned(Bodies) then
    begin
      SetLength(Settings.BodyVisibility, Bodies.Count);
      for I := 0 to Bodies.Count - 1 do
      begin
        BodyObject := Bodies.Items[I] as TJSONObject;
        JsonValue := BodyObject.Values['BodyId'];
        if JsonValue = nil then
          raise EConvertError.Create('Missing body identifier in view settings.');
        BodyIdText := JsonValue.Value;
        Settings.BodyVisibility[I].BodyId := StrToUInt64(BodyIdText);
        JsonValue := BodyObject.Values['Visible'];
        Settings.BodyVisibility[I].Visible :=
          (JsonValue <> nil) and SameText(JsonValue.Value, 'true');
      end;
    end;

    FView.ApplySettings(Settings);
    FOrbitDisplayCombo.ItemIndex := Ord(Settings.OrbitDisplayMode);
    FShowSatelliteOrbitsCheck.Checked := Settings.ShowSatelliteOrbitPaths;
    FShowApsisMarkersCheck.Checked := Settings.ShowApsisMarkers;
  except
    on E: Exception do
      MessageDlg('The scenario was opened, but its view settings were ignored.' +
        sLineBreak + E.Message, mtWarning, [mbOK], 0);
  end;
  Root.Free;
end;

procedure TForm1.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  CanClose := ConfirmScenarioReplacement;
  if not CanClose then
    Exit;

  if (FScenarioFileName <> '') and
     not SaveScenarioViewSettings(FScenarioFileName) then
    MessageDlg('The current view settings could not be saved.',
      mtWarning, [mbOK], 0);
end;

procedure TForm1.FormShow(Sender: TObject);
begin
  if FMainPlacementRestored then
    Exit;

  FMainPlacementRestored := True;
  RestoreWindowPlacement(Self, 'Main', 1100, 720);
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
    if not SaveScenarioViewSettings(FScenarioFileName) then
      MessageDlg('The scenario was saved, but its view settings could not be saved.',
        mtWarning, [mbOK], 0);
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
  begin
    Result := True;
    if (FScenarioFileName <> '') and
       not SaveScenarioViewSettings(FScenarioFileName) then
      MessageDlg('The current view settings could not be saved.',
        mtWarning, [mbOK], 0);
    Exit;
  end;

  Answer := MessageDlg(
    'The current scenario has unsaved changes. Save them before continuing?',
    mtConfirmation, [mbYes, mbNo, mbCancel], 0);
  case Answer of
    mrYes: Result := SaveScenarioDocument;
    mrNo:
      begin
        Result := True;
        if (FScenarioFileName <> '') and
           not SaveScenarioViewSettings(FScenarioFileName) then
          MessageDlg('The current view settings could not be saved.',
            mtWarning, [mbOK], 0);
      end;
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
  PreviousScenario := FScenario;
  FScenario := AScenario;
  FSelectedBodyId := 0;
  FPropertyEditMode := False;
  FPropertyEditingBodyId := 0;
  try
    RebuildEditorStateFromScenario;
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
  for I := 0 to FScenario.BodyCount - 1 do
    FView.SetBodyVisible(I, True);
  FView.SetOrbitDisplayMode(odmAll);
  FView.SetSatelliteOrbitPathsVisible(True);
  FView.SetApsisMarkersVisible(True);
  FOrbitDisplayCombo.ItemIndex := 0;
  FShowSatelliteOrbitsCheck.Checked := True;
  FShowApsisMarkersCheck.Checked := True;
  FScenarioFileName := AFileName;
  LoadScenarioViewSettings(FScenarioFileName);
  FScenarioModified := False;
  FCreatePlanetMode := False;
  FCreateSatelliteMode := False;
  FSatelliteParentIndex := -1;
  FView.SetPlacementMode(False);
  FCreatePlanetButton.Caption := 'Create planet';
  FCreateSatelliteButton.Caption := 'Create satellite';
  FCreatePlanetButton.Enabled := FScenario.CentralStarId <> 0;
  FHasPendingCatalogEntry := False;
  UpdateCreateSatelliteButton;
  UpdateScenarioDocumentCaption;
end;

procedure TForm1.NewScenarioClick(Sender: TObject);
var
  NewScenario: TScenario;
begin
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
    SimulationWindow := TSimulationForm.CreateSimulation(Self, InitialState, FScenario.ToJSON);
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

procedure TForm1.RestoreSimulationWindows;
var
  I: Integer;
  SimulationWindow: TSimulationForm;
begin
  for I := 0 to ComponentCount - 1 do
    if Components[I] is TSimulationForm then
    begin
      SimulationWindow := TSimulationForm(Components[I]);
      if SimulationWindow.WindowState = wsMinimized then
        SimulationWindow.WindowState := wsNormal;
      if not SimulationWindow.Visible then
        SimulationWindow.Show;
      SimulationWindow.BringToFront;
    end;
end;

procedure TForm1.RestoreSimulationWindowsClick(Sender: TObject);
begin
  RestoreSimulationWindows;
end;

procedure TForm1.WMSize(var Message: TWMSize);
begin
  inherited;
  if Message.SizeType = SIZE_MINIMIZED then
    FWasMinimized := True
  else if (Message.SizeType = SIZE_RESTORED) and FWasMinimized then
  begin
    FWasMinimized := False;
    RestoreSimulationWindows;
  end;
end;

procedure TForm1.ResetViewButtonClick(Sender: TObject);
begin
  FView.ResetCamera;
end;

procedure TForm1.SetStatusMessage(const AText: string);
begin
  if Assigned(FStatusBar) then
    FStatusBar.SimpleText := AText;
end;

end.