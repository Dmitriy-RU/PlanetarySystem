unit PlanetarySystem.UI.TrajectorySettings;

interface

type
  TTimeStepDisplayUnit = (tsduDays, tsduSeconds);

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU,
  ATimeStepDays, AInfluenceThreshold, APredictionHorizonDays: Double;
  var AAdaptiveRecording: Boolean;
  var ATimeStepUnit: TTimeStepDisplayUnit): Boolean;
procedure LoadTrajectorySettings(out AHistoryDays, ADistanceAU: Double;
  out AAdaptiveRecording: Boolean);
procedure SaveTrajectorySettings(const AHistoryDays, ADistanceAU: Double;
  const AAdaptiveRecording: Boolean);
procedure LoadTimeStepSettings(out ATimeStepDays: Double;
  out ATimeStepUnit: TTimeStepDisplayUnit);
procedure SaveTimeStepSettings(const ATimeStepDays: Double;
  const ATimeStepUnit: TTimeStepDisplayUnit);
procedure LoadEncounterSettings(out AInfluenceThreshold,
  APredictionHorizonDays: Double);
procedure SaveEncounterSettings(const AInfluenceThreshold,
  APredictionHorizonDays: Double);

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.UITypes,
  System.JSON,
  System.Math,
  PlanetarySystem.Core.NumericFormat,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.Controls,
  Vcl.Dialogs,
  Vcl.ExtCtrls;

type
  TTimeStepUnitChangeHandler = class(TComponent)
  private
    FEdit: TEdit;
    FCombo: TComboBox;
    FPreviousIndex: Integer;
    procedure ComboChange(Sender: TObject);
  public
    constructor Create(AOwner: TComponent; AEdit: TEdit;
      ACombo: TComboBox);
  end;

constructor TTimeStepUnitChangeHandler.Create(AOwner: TComponent;
  AEdit: TEdit; ACombo: TComboBox);
begin
  inherited Create(AOwner);
  FEdit := AEdit;
  FCombo := ACombo;
  FPreviousIndex := FCombo.ItemIndex;
  FCombo.OnChange := ComboChange;
end;

procedure TTimeStepUnitChangeHandler.ComboChange(Sender: TObject);
var
  Value: Double;
  FS: TFormatSettings;
begin
  if (FPreviousIndex >= 0) and (FCombo.ItemIndex >= 0) and
     (FPreviousIndex <> FCombo.ItemIndex) then
  begin
    FS := TFormatSettings.Invariant;
    if TryStrToFloat(Trim(FEdit.Text), Value, FS) then
    begin
      if (FPreviousIndex = 0) and (FCombo.ItemIndex = 1) then
        Value := Value * 86400.0
      else if (FPreviousIndex = 1) and (FCombo.ItemIndex = 0) then
        Value := Value / 86400.0;
      FEdit.Text := DoubleToStringRoundTrip(Value, FS);
    end;
  end;
  FPreviousIndex := FCombo.ItemIndex;
end;

function SettingsFileName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.json');
end;

procedure LoadTrajectorySettings(out AHistoryDays, ADistanceAU: Double;
  out AAdaptiveRecording: Boolean);
var
  RootValue, SettingsValue, Value: TJSONValue;
  Root, Settings: TJSONObject;
  FS: TFormatSettings;
begin
  AHistoryDays := 1000.0;
  ADistanceAU := 0.001;
  AAdaptiveRecording := True;
  if not TFile.Exists(SettingsFileName) then
    Exit;
  RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
  try
    if not (RootValue is TJSONObject) then
      Exit;
    Root := TJSONObject(RootValue);
    SettingsValue := Root.GetValue('TrajectorySettings');
    if not (SettingsValue is TJSONObject) then
      Exit;
    Settings := TJSONObject(SettingsValue);
    FS := TFormatSettings.Invariant;
    Value := Settings.GetValue('HistoryDays');
    if Assigned(Value) then
      TryStrToFloat(Value.Value, AHistoryDays, FS);
    Value := Settings.GetValue('DistanceAU');
    if Assigned(Value) then
      TryStrToFloat(Value.Value, ADistanceAU, FS);
    Value := Settings.GetValue('AdaptiveRecording');
    if Assigned(Value) then
      AAdaptiveRecording := SameText(Value.Value, 'true');
    if IsNan(AHistoryDays) or IsInfinite(AHistoryDays) or
       (AHistoryDays < 1.0) or (AHistoryDays > 10000000.0) then
      AHistoryDays := 1000.0;
    if IsNan(ADistanceAU) or IsInfinite(ADistanceAU) or
       (ADistanceAU <= 0.0) or (ADistanceAU > 1000.0) then
      ADistanceAU := 0.001;
  finally
    RootValue.Free;
  end;
end;

procedure SaveTrajectorySettings(const AHistoryDays, ADistanceAU: Double;
  const AAdaptiveRecording: Boolean);
var
  RootValue: TJSONValue;
  Root, Settings: TJSONObject;
  Pair: TJSONPair;
begin
  Root := nil;
  if TFile.Exists(SettingsFileName) then
  begin
    RootValue := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
    if RootValue is TJSONObject then
      Root := TJSONObject(RootValue)
    else
      RootValue.Free;
  end;
  if not Assigned(Root) then
    Root := TJSONObject.Create;
  try
    Settings := TJSONObject.Create;
    Settings.AddPair('HistoryDays', TJSONNumber.Create(DoubleToStringRoundTrip(AHistoryDays, TFormatSettings.Invariant)));
    Settings.AddPair('DistanceAU', TJSONNumber.Create(DoubleToStringRoundTrip(ADistanceAU, TFormatSettings.Invariant)));
    Settings.AddPair('AdaptiveRecording', TJSONBool.Create(AAdaptiveRecording));
    Pair := Root.RemovePair('TrajectorySettings');
    Pair.Free;
    Root.AddPair('TrajectorySettings', Settings);
    TFile.WriteAllText(SettingsFileName, Root.Format(2), TEncoding.UTF8);
  finally
    Root.Free;
  end;
end;

procedure LoadTimeStepSettings(out ATimeStepDays: Double;
  out ATimeStepUnit: TTimeStepDisplayUnit);
var
  RootValue, SettingsValue, Value: TJSONValue;
  Root, Settings: TJSONObject;
  FS: TFormatSettings;
  UnitText: string;
begin
  ATimeStepDays := 0.01;
  ATimeStepUnit := tsduDays;
  if not TFile.Exists(SettingsFileName) then
    Exit;

  RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
  try
    if not (RootValue is TJSONObject) then
      Exit;
    Root := TJSONObject(RootValue);
    SettingsValue := Root.GetValue('SimulationSettings');
    if not (SettingsValue is TJSONObject) then
      Exit;
    Settings := TJSONObject(SettingsValue);
    Value := Settings.GetValue('TimeStepDays');
    FS := TFormatSettings.Invariant;
    if Assigned(Value) and not TryStrToFloat(Value.Value, ATimeStepDays, FS) then
      ATimeStepDays := 0.01;
    Value := Settings.GetValue('TimeStepUnit');
    if Assigned(Value) then
    begin
      UnitText := LowerCase(Value.Value);
      if UnitText = 'seconds' then
        ATimeStepUnit := tsduSeconds
      else
        ATimeStepUnit := tsduDays;
    end;
    if IsNan(ATimeStepDays) or IsInfinite(ATimeStepDays) or
       (ATimeStepDays <= 0.0) then
      ATimeStepDays := 0.01;
  finally
    RootValue.Free;
  end;
end;

procedure SaveTimeStepSettings(const ATimeStepDays: Double;
  const ATimeStepUnit: TTimeStepDisplayUnit);
var
  RootValue, SettingsValue: TJSONValue;
  Root, Settings: TJSONObject;
  Pair: TJSONPair;
  UnitText: string;
begin
  Root := nil;
  if TFile.Exists(SettingsFileName) then
  begin
    RootValue := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
    if RootValue is TJSONObject then
      Root := TJSONObject(RootValue)
    else
      RootValue.Free;
  end;
  if not Assigned(Root) then
    Root := TJSONObject.Create;
  try
    SettingsValue := Root.GetValue('SimulationSettings');
    if SettingsValue is TJSONObject then
      Settings := TJSONObject(SettingsValue)
    else
    begin
      Settings := TJSONObject.Create;
      Pair := Root.RemovePair('SimulationSettings');
      Pair.Free;
      Root.AddPair('SimulationSettings', Settings);
    end;

    if ATimeStepUnit = tsduSeconds then
      UnitText := 'seconds'
    else
      UnitText := 'days';
    Pair := Settings.RemovePair('TimeStepDays');
    Pair.Free;
    Pair := Settings.RemovePair('TimeStepUnit');
    Pair.Free;
    Settings.AddPair('TimeStepDays', TJSONNumber.Create(DoubleToStringRoundTrip(ATimeStepDays, TFormatSettings.Invariant)));
    Settings.AddPair('TimeStepUnit', UnitText);
    TFile.WriteAllText(SettingsFileName, Root.Format(2), TEncoding.UTF8);
  finally
    Root.Free;
  end;
end;

procedure LoadEncounterSettings(out AInfluenceThreshold,
  APredictionHorizonDays: Double);
var
  RootValue, SettingsValue, Value: TJSONValue;
  Root, Settings: TJSONObject;
  FS: TFormatSettings;
begin
  AInfluenceThreshold := 0.01;
  APredictionHorizonDays := 0.0;
  if not TFile.Exists(SettingsFileName) then
    Exit;
  RootValue := TJSONObject.ParseJSONValue(
    TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
  try
    if not (RootValue is TJSONObject) then
      Exit;
    Root := TJSONObject(RootValue);
    SettingsValue := Root.GetValue('SimulationSettings');
    if not (SettingsValue is TJSONObject) then
      Exit;
    Settings := TJSONObject(SettingsValue);
    FS := TFormatSettings.Invariant;
    Value := Settings.GetValue('EncounterInfluenceThreshold');
    if Assigned(Value) and not TryStrToFloat(Value.Value,
      AInfluenceThreshold, FS) then
      AInfluenceThreshold := 0.01;
    Value := Settings.GetValue('EncounterPredictionHorizonDays');
    if Assigned(Value) and not TryStrToFloat(Value.Value,
      APredictionHorizonDays, FS) then
      APredictionHorizonDays := 0.0;
    if IsNan(AInfluenceThreshold) or IsInfinite(AInfluenceThreshold) or
       (AInfluenceThreshold <= 0.0) or (AInfluenceThreshold >= 1.0) then
      AInfluenceThreshold := 0.01;
    if IsNan(APredictionHorizonDays) or IsInfinite(APredictionHorizonDays) or
       (APredictionHorizonDays < 0.0) then
      APredictionHorizonDays := 0.0;
  finally
    RootValue.Free;
  end;
end;

procedure SaveEncounterSettings(const AInfluenceThreshold,
  APredictionHorizonDays: Double);
var
  RootValue, SettingsValue: TJSONValue;
  Root, Settings: TJSONObject;
  Pair: TJSONPair;
begin
  Root := nil;
  if TFile.Exists(SettingsFileName) then
  begin
    RootValue := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
    if RootValue is TJSONObject then
      Root := TJSONObject(RootValue)
    else
      RootValue.Free;
  end;
  if not Assigned(Root) then
    Root := TJSONObject.Create;
  try
    SettingsValue := Root.GetValue('SimulationSettings');
    if SettingsValue is TJSONObject then
      Settings := TJSONObject(SettingsValue)
    else
    begin
      Settings := TJSONObject.Create;
      Pair := Root.RemovePair('SimulationSettings');
      Pair.Free;
      Root.AddPair('SimulationSettings', Settings);
    end;
    Pair := Settings.RemovePair('EncounterInfluenceThreshold');
    Pair.Free;
    Pair := Settings.RemovePair('EncounterPredictionHorizonDays');
    Pair.Free;
    Settings.AddPair('EncounterInfluenceThreshold',
      TJSONNumber.Create(DoubleToStringRoundTrip(AInfluenceThreshold, TFormatSettings.Invariant)));
    Settings.AddPair('EncounterPredictionHorizonDays',
      TJSONNumber.Create(DoubleToStringRoundTrip(APredictionHorizonDays, TFormatSettings.Invariant)));
    TFile.WriteAllText(SettingsFileName, Root.Format(2), TEncoding.UTF8);
  finally
    Root.Free;
  end;
end;

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU,
  ATimeStepDays, AInfluenceThreshold, APredictionHorizonDays: Double;
  var AAdaptiveRecording: Boolean;
  var ATimeStepUnit: TTimeStepDisplayUnit): Boolean;
var
  Dialog: TForm;
  TimeStepLabel, HistoryLabel, DistanceLabel, InfluenceLabel,
    HorizonLabel: TLabel;
  TimeStepEdit, HistoryEdit, DistanceEdit, InfluenceEdit,
    HorizonEdit: TEdit;
  AdaptiveRecordingCheckBox: TCheckBox;
  TimeStepUnitCombo: TComboBox;
  UnitChangeHandler: TTimeStepUnitChangeHandler;
  OKButton, CancelButton: TButton;
  FS: TFormatSettings;
  NewTimeStepValue, NewTimeStepDays, NewHistoryDays, NewDistanceAU,
    NewInfluenceThreshold: Double;
begin
  Result := False;
  FS := TFormatSettings.Invariant;
  Dialog := TForm.CreateNew(nil);
  try
    Dialog.Caption := 'Simulation settings';
    Dialog.Position := poScreenCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.ClientWidth := 470;
    Dialog.ClientHeight := 318;
    Dialog.Font.Name := 'Segoe UI';
    Dialog.Font.Size := 9;

    TimeStepLabel := TLabel.Create(Dialog);
    TimeStepLabel.Parent := Dialog;
    TimeStepLabel.SetBounds(16, 18, 190, 22);
    TimeStepLabel.Caption := 'Integration step:';

    TimeStepEdit := TEdit.Create(Dialog);
    TimeStepEdit.Parent := Dialog;
    TimeStepEdit.SetBounds(214, 14, 132, 26);
    if ATimeStepUnit = tsduSeconds then
      TimeStepEdit.Text := DoubleToStringRoundTrip(ATimeStepDays * 86400.0, FS)
    else
      TimeStepEdit.Text := DoubleToStringRoundTrip(ATimeStepDays, FS);

    TimeStepUnitCombo := TComboBox.Create(Dialog);
    TimeStepUnitCombo.Parent := Dialog;
    TimeStepUnitCombo.SetBounds(354, 14, 80, 26);
    TimeStepUnitCombo.Style := csDropDownList;
    TimeStepUnitCombo.Items.Add('days');
    TimeStepUnitCombo.Items.Add('seconds');
    if ATimeStepUnit = tsduSeconds then
      TimeStepUnitCombo.ItemIndex := 1
    else
      TimeStepUnitCombo.ItemIndex := 0;
    UnitChangeHandler := TTimeStepUnitChangeHandler.Create(Dialog,
      TimeStepEdit, TimeStepUnitCombo);

    HistoryLabel := TLabel.Create(Dialog);
    HistoryLabel.Parent := Dialog;
    HistoryLabel.SetBounds(16, 58, 190, 22);
    HistoryLabel.Caption := 'History length (days):';

    HistoryEdit := TEdit.Create(Dialog);
    HistoryEdit.Parent := Dialog;
    HistoryEdit.SetBounds(214, 54, 220, 26);
    HistoryEdit.Text := DoubleToStringRoundTrip(AHistoryDays, FS);

    DistanceLabel := TLabel.Create(Dialog);
    DistanceLabel.Parent := Dialog;
    DistanceLabel.SetBounds(16, 94, 190, 22);
    DistanceLabel.Caption := 'Point spacing (AU):';

    DistanceEdit := TEdit.Create(Dialog);
    DistanceEdit.Parent := Dialog;
    DistanceEdit.SetBounds(214, 90, 220, 26);
    DistanceEdit.Text := DoubleToStringRoundTrip(ADistanceAU, FS);

    InfluenceLabel := TLabel.Create(Dialog);
    InfluenceLabel.Parent := Dialog;
    InfluenceLabel.SetBounds(16, 130, 190, 22);
    InfluenceLabel.Caption := 'Influence threshold (0..1):';

    InfluenceEdit := TEdit.Create(Dialog);
    InfluenceEdit.Parent := Dialog;
    InfluenceEdit.SetBounds(214, 126, 220, 26);
    InfluenceEdit.Text := DoubleToStringRoundTrip(AInfluenceThreshold, FS);

    HorizonLabel := TLabel.Create(Dialog);
    HorizonLabel.Parent := Dialog;
    HorizonLabel.SetBounds(16, 166, 190, 22);
    HorizonLabel.Caption := 'Prediction horizon (days):';

    HorizonEdit := TEdit.Create(Dialog);
    HorizonEdit.Parent := Dialog;
    HorizonEdit.SetBounds(214, 162, 220, 26);
    HorizonEdit.Text := DoubleToStringRoundTrip(APredictionHorizonDays, FS);
    HorizonEdit.Enabled := False;

    AdaptiveRecordingCheckBox := TCheckBox.Create(Dialog);
    AdaptiveRecordingCheckBox.Parent := Dialog;
    AdaptiveRecordingCheckBox.SetBounds(16, 202, 418, 24);
    AdaptiveRecordingCheckBox.Caption :=
      'Adaptive recording (off: every integration step)';
    AdaptiveRecordingCheckBox.Checked := AAdaptiveRecording;

    OKButton := TButton.Create(Dialog);
    OKButton.Parent := Dialog;
    OKButton.SetBounds(276, 266, 72, 30);
    OKButton.Caption := 'OK';
    OKButton.ModalResult := mrOk;
    OKButton.Default := True;

    CancelButton := TButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(356, 266, 78, 30);
    CancelButton.Caption := 'Cancel';
    CancelButton.ModalResult := mrCancel;
    CancelButton.Cancel := True;

    if Dialog.ShowModal <> mrOk then
      Exit;

    if not TryStrToFloat(Trim(TimeStepEdit.Text), NewTimeStepValue, FS) or
       IsNan(NewTimeStepValue) or IsInfinite(NewTimeStepValue) or
       (NewTimeStepValue <= 0.0) then
    begin
      MessageDlg('Integration step must be a finite positive number.',
        mtError, [mbOK], 0);
      Exit;
    end;
    if TimeStepUnitCombo.ItemIndex = 1 then
      NewTimeStepDays := NewTimeStepValue / 86400.0
    else
      NewTimeStepDays := NewTimeStepValue;
    if IsNan(NewTimeStepDays) or IsInfinite(NewTimeStepDays) or
       (NewTimeStepDays <= 0.0) then
    begin
      MessageDlg('Integration step is outside the supported numeric range.',
        mtError, [mbOK], 0);
      Exit;
    end;

    if not TryStrToFloat(Trim(HistoryEdit.Text), NewHistoryDays, FS) or
       (NewHistoryDays < 1.0) or (NewHistoryDays > 10000000.0) then
    begin
      MessageDlg('History length must be between 1 and 10000000 days.',
        mtError, [mbOK], 0);
      Exit;
    end;
    if not TryStrToFloat(Trim(DistanceEdit.Text), NewDistanceAU, FS) or
       (NewDistanceAU <= 0.0) or (NewDistanceAU > 1000.0) then
    begin
      MessageDlg('Point spacing must be greater than 0 and no greater than 1000 AU.',
        mtError, [mbOK], 0);
      Exit;
    end;

    if not TryStrToFloat(Trim(InfluenceEdit.Text),
      NewInfluenceThreshold, FS) or IsNan(NewInfluenceThreshold) or
      IsInfinite(NewInfluenceThreshold) or (NewInfluenceThreshold <= 0.0) or
      (NewInfluenceThreshold >= 1.0) then
    begin
      MessageDlg('Influence threshold must be greater than 0 and less than 1.',
        mtError, [mbOK], 0);
      Exit;
    end;
    AInfluenceThreshold := NewInfluenceThreshold;
    // The prediction horizon is intentionally disabled until prediction
    // is implemented; retain the persisted value without editing it.

    ATimeStepDays := NewTimeStepDays;
    if TimeStepUnitCombo.ItemIndex = 1 then
      ATimeStepUnit := tsduSeconds
    else
      ATimeStepUnit := tsduDays;
    AHistoryDays := NewHistoryDays;
    ADistanceAU := NewDistanceAU;
    AAdaptiveRecording := AdaptiveRecordingCheckBox.Checked;
    Result := True;
  finally
    Dialog.Free;
  end;
end;

end.
