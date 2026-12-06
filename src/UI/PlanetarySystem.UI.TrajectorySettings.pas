unit PlanetarySystem.UI.TrajectorySettings;

interface

type
  TTimeStepDisplayUnit = (tsduDays, tsduSeconds);

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU,
  ATimeStepDays: Double; var ATimeStepUnit: TTimeStepDisplayUnit): Boolean;
procedure LoadTrajectorySettings(out AHistoryDays, ADistanceAU: Double);
procedure SaveTrajectorySettings(const AHistoryDays, ADistanceAU: Double);
procedure LoadTimeStepSettings(out ATimeStepDays: Double;
  out ATimeStepUnit: TTimeStepDisplayUnit);
procedure SaveTimeStepSettings(const ATimeStepDays: Double;
  const ATimeStepUnit: TTimeStepDisplayUnit);

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.JSON,
  System.Math,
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
      FEdit.Text := FloatToStr(Value, FS);
    end;
  end;
  FPreviousIndex := FCombo.ItemIndex;
end;

function SettingsFileName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.json');
end;

procedure LoadTrajectorySettings(out AHistoryDays, ADistanceAU: Double);
var
  RootValue, SettingsValue, Value: TJSONValue;
  Root, Settings: TJSONObject;
  FS: TFormatSettings;
begin
  AHistoryDays := 1000.0;
  ADistanceAU := 0.001;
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

procedure SaveTrajectorySettings(const AHistoryDays, ADistanceAU: Double);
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
    Settings.AddPair('HistoryDays', TJSONNumber.Create(AHistoryDays));
    Settings.AddPair('DistanceAU', TJSONNumber.Create(ADistanceAU));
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
  RootValue: TJSONValue;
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
    if ATimeStepUnit = tsduSeconds then
      UnitText := 'seconds'
    else
      UnitText := 'days';
    Settings := TJSONObject.Create;
    Settings.AddPair('TimeStepDays', TJSONNumber.Create(ATimeStepDays));
    Settings.AddPair('TimeStepUnit', UnitText);
    Pair := Root.RemovePair('SimulationSettings');
    Pair.Free;
    Root.AddPair('SimulationSettings', Settings);
    TFile.WriteAllText(SettingsFileName, Root.Format(2), TEncoding.UTF8);
  finally
    Root.Free;
  end;
end;

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU,
  ATimeStepDays: Double; var ATimeStepUnit: TTimeStepDisplayUnit): Boolean;
var
  Dialog: TForm;
  TimeStepLabel, HistoryLabel, DistanceLabel: TLabel;
  TimeStepEdit, HistoryEdit, DistanceEdit: TEdit;
  TimeStepUnitCombo: TComboBox;
  UnitChangeHandler: TTimeStepUnitChangeHandler;
  OKButton, CancelButton: TButton;
  FS: TFormatSettings;
  NewTimeStepValue, NewTimeStepDays, NewHistoryDays, NewDistanceAU: Double;
begin
  Result := False;
  FS := TFormatSettings.Invariant;
  Dialog := TForm.CreateNew(nil);
  try
    Dialog.Caption := 'Simulation settings';
    Dialog.Position := poScreenCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.ClientWidth := 450;
    Dialog.ClientHeight := 198;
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
      TimeStepEdit.Text := FloatToStr(ATimeStepDays * 86400.0, FS)
    else
      TimeStepEdit.Text := FloatToStr(ATimeStepDays, FS);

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
    HistoryEdit.Text := FloatToStr(AHistoryDays, FS);

    DistanceLabel := TLabel.Create(Dialog);
    DistanceLabel.Parent := Dialog;
    DistanceLabel.SetBounds(16, 94, 190, 22);
    DistanceLabel.Caption := 'Point spacing (AU):';

    DistanceEdit := TEdit.Create(Dialog);
    DistanceEdit.Parent := Dialog;
    DistanceEdit.SetBounds(214, 90, 220, 26);
    DistanceEdit.Text := FloatToStr(ADistanceAU, FS);

    OKButton := TButton.Create(Dialog);
    OKButton.Parent := Dialog;
    OKButton.SetBounds(256, 150, 84, 30);
    OKButton.Caption := 'OK';
    OKButton.ModalResult := mrOk;
    OKButton.Default := True;

    CancelButton := TButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(350, 150, 84, 30);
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

    ATimeStepDays := NewTimeStepDays;
    if TimeStepUnitCombo.ItemIndex = 1 then
      ATimeStepUnit := tsduSeconds
    else
      ATimeStepUnit := tsduDays;
    AHistoryDays := NewHistoryDays;
    ADistanceAU := NewDistanceAU;
    Result := True;
  finally
    Dialog.Free;
  end;
end;

end.
