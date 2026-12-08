unit PlanetarySystem.UI.SimulationAuxiliaryForms;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  PlanetarySystem.Core.State,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Engine,
  PlanetarySystem.Simulation.Events;

type
  TSimulationEventsForm = class(TForm)
  private
    FEngine: TSimulationEngine;
    FHeader: TPanel;
    FOptionsPanel: TPanel;
    FPauseOnEncounterCheckBox: TCheckBox;
    FPauseOnEscapeCheckBox: TCheckBox;
    FEventCountLabel: TLabel;
    FEventFilter: TComboBox;
    FEventBodyFilter: TEdit;
    FEventDetails: TMemo;
    FEventList: TListView;
    FLastEventSequence: UInt64;
    FDirty: Boolean;
    procedure EventFilterChange(Sender: TObject);
    procedure EventPauseOptionsChange(Sender: TObject);
    procedure EventListSelectItem(Sender: TObject; Item: TListItem;
      Selected: Boolean);
    procedure UpdateEventDetails;
    procedure FormCloseHandler(Sender: TObject; var Action: TCloseAction);
    procedure SetEngine(AEngine: TSimulationEngine);
  public
    constructor CreateForSimulation(AOwner: TComponent;
      AEngine: TSimulationEngine; const AInstanceIndex: Integer);
    property Engine: TSimulationEngine write SetEngine;
    destructor Destroy; override;
    procedure RefreshEvents;
  end;

  TSimulationInformationForm = class(TForm)
  private
    FDiagnosticsLabel: TLabel;
    FOrbitLabel: TLabel;
    FInitialEnergy: Double;
    FInitialLinearMomentum: TVector3D;
    FInitialAngularMomentum: TVector3D;
    FHasInitialEnergy: Boolean;
    procedure FormCloseHandler(Sender: TObject; var Action: TCloseAction);
  public
    constructor CreateForSimulation(AOwner: TComponent;
      const AInstanceIndex: Integer);
    destructor Destroy; override;
    procedure UpdateState(const AState: TSystemState;
      const ASetReference: Boolean = False);
  end;

implementation

uses
  System.Math,
  PlanetarySystem.UI.WindowPlacement,
  PlanetarySystem.Physics.Diagnostics.System,
  PlanetarySystem.Physics.Orbits.Elements;

function VectorLength(const AVector: TVector3D): Double;
begin
  Result := Sqrt(AVector.X * AVector.X +
    AVector.Y * AVector.Y + AVector.Z * AVector.Z);
end;

constructor TSimulationEventsForm.CreateForSimulation(AOwner: TComponent;
  AEngine: TSimulationEngine; const AInstanceIndex: Integer);
var
  EventPanel: TPanel;
begin
  inherited CreateNew(AOwner);
  FEngine := AEngine;
  Caption := 'Simulation events';
  Position := poDesigned;
  BorderStyle := bsSizeable;
  Width := 1100;
  Height := 430;
  OnClose := FormCloseHandler;

  EventPanel := TPanel.Create(Self);
  EventPanel.Parent := Self;
  EventPanel.Align := alClient;
  EventPanel.BevelOuter := bvNone;

  FHeader := TPanel.Create(Self);
  FHeader.Parent := EventPanel;
  FHeader.Align := alTop;
  FHeader.Height := 34;
  FHeader.BevelOuter := bvNone;

  FOptionsPanel := TPanel.Create(Self);
  FOptionsPanel.Parent := EventPanel;
  FOptionsPanel.Align := alTop;
  FOptionsPanel.Height := 30;
  FOptionsPanel.BevelOuter := bvNone;

  FPauseOnEncounterCheckBox := TCheckBox.Create(Self);
  FPauseOnEncounterCheckBox.Parent := FOptionsPanel;
  FPauseOnEncounterCheckBox.SetBounds(8, 4, 250, 22);
  FPauseOnEncounterCheckBox.Caption := 'Pause on gravitational encounter';
  FPauseOnEncounterCheckBox.OnClick := EventPauseOptionsChange;

  FPauseOnEscapeCheckBox := TCheckBox.Create(Self);
  FPauseOnEscapeCheckBox.Parent := FOptionsPanel;
  FPauseOnEscapeCheckBox.SetBounds(270, 4, 220, 22);
  FPauseOnEscapeCheckBox.Caption := 'Pause on escape candidate';
  FPauseOnEscapeCheckBox.OnClick := EventPauseOptionsChange;

  FEventCountLabel := TLabel.Create(Self);
  FEventCountLabel.Parent := FHeader;
  FEventCountLabel.Align := alLeft;
  FEventCountLabel.Width := 125;
  FEventCountLabel.Layout := tlCenter;
  FEventCountLabel.Caption := 'Events: 0';

  FEventFilter := TComboBox.Create(Self);
  FEventFilter.Parent := FHeader;
  FEventFilter.Align := alLeft;
  FEventFilter.Width := 170;
  FEventFilter.Style := csDropDownList;
  FEventFilter.Items.Add('All event types');
  FEventFilter.Items.Add('Gravitational encounters');
  FEventFilter.Items.Add('Escape candidates');
  FEventFilter.ItemIndex := 0;
  FEventFilter.OnChange := EventFilterChange;

  FEventBodyFilter := TEdit.Create(Self);
  FEventBodyFilter.Parent := FHeader;
  FEventBodyFilter.Align := alClient;
  FEventBodyFilter.TextHint := 'Filter by body name';
  FEventBodyFilter.OnChange := EventFilterChange;

  FEventDetails := TMemo.Create(Self);
  FEventDetails.Parent := EventPanel;
  FEventDetails.Align := alRight;
  FEventDetails.Width := 330;
  FEventDetails.ReadOnly := True;
  FEventDetails.ScrollBars := ssVertical;
  FEventDetails.WordWrap := False;
  FEventDetails.Lines.Text := 'Select an event to inspect its details';

  FEventList := TListView.Create(Self);
  FEventList.Parent := EventPanel;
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
  FDirty := True;

  RestoreWindowPlacement(Self, 'SimulationEvents', 1100, 430);
  if AInstanceIndex > 1 then
  begin
    Left := Left + 28 * (AInstanceIndex - 1);
    Top := Top + 28 * (AInstanceIndex - 1);
  end;
end;

destructor TSimulationEventsForm.Destroy;
begin
  SaveWindowPlacement(Self, 'SimulationEvents');
  inherited;
end;

procedure TSimulationEventsForm.SetEngine(AEngine: TSimulationEngine);
begin
  FEngine := AEngine;
  FPauseOnEncounterCheckBox.Checked := False;
  FPauseOnEscapeCheckBox.Checked := False;
  FDirty := True;
  FLastEventSequence := 0;
  RefreshEvents;
end;

procedure TSimulationEventsForm.FormCloseHandler(Sender: TObject;
  var Action: TCloseAction);
begin
  SaveWindowPlacement(Self, 'SimulationEvents');
  Action := caHide;
end;

procedure TSimulationEventsForm.EventPauseOptionsChange(Sender: TObject);
begin
  if not Assigned(FEngine) then
    Exit;
  FEngine.PauseOnGravitationalEncounter :=
    FPauseOnEncounterCheckBox.Checked;
  FEngine.PauseOnEscapeCandidate := FPauseOnEscapeCheckBox.Checked;
end;

procedure TSimulationEventsForm.EventFilterChange(Sender: TObject);
begin
  FDirty := True;
  RefreshEvents;
end;

procedure TSimulationEventsForm.EventListSelectItem(Sender: TObject;
  Item: TListItem; Selected: Boolean);
begin
  if Selected then
    UpdateEventDetails;
end;

procedure TSimulationEventsForm.RefreshEvents;
const
  MaximumVisibleEvents = 200;
var
  Events: TArray<TSystemEvent>;
  Event: TSystemEvent;
  I, FirstIndex: Integer;
  FilterText, BodyText, KindText, SequenceText, SelectedSequence: string;
  Item: TListItem;
begin
  if not Assigned(FEngine) or not Assigned(FEventList) then
    Exit;

  Events := FEngine.GetEventsSnapshot;
  if not FDirty then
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
  FDirty := False;
  FEventCountLabel.Caption := Format('Events: %d', [FEngine.EventCount]);
  UpdateEventDetails;
end;

procedure TSimulationEventsForm.UpdateEventDetails;
var
  Events: TArray<TSystemEvent>;
  Event: TSystemEvent;
  I: Integer;
  Sequence: UInt64;
  SequenceText, KindText: string;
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

  FEventDetails.Lines.Text :=
    'This event is no longer retained in the journal';
end;

constructor TSimulationInformationForm.CreateForSimulation(AOwner: TComponent;
  const AInstanceIndex: Integer);
begin
  inherited CreateNew(AOwner);
  Caption := 'Simulation information';
  Position := poDesigned;
  BorderStyle := bsSizeable;
  Width := 900;
  Height := 320;
  OnClose := FormCloseHandler;

  FDiagnosticsLabel := TLabel.Create(Self);
  FDiagnosticsLabel.Parent := Self;
  FDiagnosticsLabel.AutoSize := False;
  FDiagnosticsLabel.SetBounds(8, 8, 860, 24);
  FDiagnosticsLabel.Anchors := [akLeft, akTop, akRight];
  FDiagnosticsLabel.Caption := 'Diagnostics unavailable';

  FOrbitLabel := TLabel.Create(Self);
  FOrbitLabel.Parent := Self;
  FOrbitLabel.AutoSize := False;
  FOrbitLabel.SetBounds(8, 40, 860, 260);
  FOrbitLabel.Anchors := [akLeft, akTop, akRight, akBottom];
  FOrbitLabel.Font.Size := 9;
  FOrbitLabel.WordWrap := True;
  FOrbitLabel.Caption := 'Orbital elements unavailable';

  RestoreWindowPlacement(Self, 'SimulationInformation', 900, 320);
  if AInstanceIndex > 1 then
  begin
    Left := Left + 28 * (AInstanceIndex - 1);
    Top := Top + 28 * (AInstanceIndex - 1);
  end;
end;

destructor TSimulationInformationForm.Destroy;
begin
  SaveWindowPlacement(Self, 'SimulationInformation');
  inherited;
end;

procedure TSimulationInformationForm.FormCloseHandler(Sender: TObject;
  var Action: TCloseAction);
begin
  SaveWindowPlacement(Self, 'SimulationInformation');
  Action := caHide;
end;

procedure TSimulationInformationForm.UpdateState(const AState: TSystemState;
  const ASetReference: Boolean);
var
  Values: TSystemDiagnosticsData;
  EnergyErrorPercent, MomentumDrift, AngularMomentumDrift: Double;
  MomentumDifference, AngularMomentumDifference: TVector3D;
  EnergyText: string;
  CentralIndex, I: Integer;
  Elements: TOrbitalElements;
  RegimeText, SemiMajorText, PeriodText, ApoapsisText: string;
  CentralName, OrbitingName, LineText: string;
begin
  if not Assigned(AState) then
    Exit;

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
  AngularMomentumDifference.X := Values.AngularMomentum.X -
    FInitialAngularMomentum.X;
  AngularMomentumDifference.Y := Values.AngularMomentum.Y -
    FInitialAngularMomentum.Y;
  AngularMomentumDifference.Z := Values.AngularMomentum.Z -
    FInitialAngularMomentum.Z;
  MomentumDrift := VectorLength(MomentumDifference);
  AngularMomentumDrift := VectorLength(AngularMomentumDifference);

  FDiagnosticsLabel.Caption := Format(
    '%s  |  dP: %.6g  solar-mass AU/day  |  dL: %.6g  solar-mass AU^2/day',
    [EnergyText, MomentumDrift, AngularMomentumDrift]);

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
      Elements := TOrbitalElementsCalculator.Calculate(AState, CentralIndex, I);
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

end.
