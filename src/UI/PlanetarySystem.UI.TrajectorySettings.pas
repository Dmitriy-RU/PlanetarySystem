unit PlanetarySystem.UI.TrajectorySettings;

interface

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU: Double): Boolean;
procedure LoadTrajectorySettings(out AHistoryDays, ADistanceAU: Double);
procedure SaveTrajectorySettings(const AHistoryDays, ADistanceAU: Double);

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

function ExecuteTrajectorySettings(var AHistoryDays, ADistanceAU: Double): Boolean;
var
  Dialog: TForm;
  HistoryLabel, DistanceLabel: TLabel;
  HistoryEdit, DistanceEdit: TEdit;
  OKButton, CancelButton: TButton;
  FS: TFormatSettings;
  NewHistoryDays, NewDistanceAU: Double;
begin
  Result := False;
  FS := TFormatSettings.Invariant;
  Dialog := TForm.CreateNew(nil);
  try
    Dialog.Caption := 'Trajectory history settings';
    Dialog.Position := poScreenCenter;
    Dialog.BorderStyle := bsDialog;
    Dialog.ClientWidth := 390;
    Dialog.ClientHeight := 166;
    Dialog.Font.Name := 'Segoe UI';
    Dialog.Font.Size := 9;

    HistoryLabel := TLabel.Create(Dialog);
    HistoryLabel.Parent := Dialog;
    HistoryLabel.SetBounds(16, 18, 210, 22);
    HistoryLabel.Caption := 'History length (simulation days):';

    HistoryEdit := TEdit.Create(Dialog);
    HistoryEdit.Parent := Dialog;
    HistoryEdit.SetBounds(250, 14, 122, 26);
    HistoryEdit.Text := FloatToStr(AHistoryDays, FS);

    DistanceLabel := TLabel.Create(Dialog);
    DistanceLabel.Parent := Dialog;
    DistanceLabel.SetBounds(16, 54, 210, 22);
    DistanceLabel.Caption := 'Point spacing (AU):';

    DistanceEdit := TEdit.Create(Dialog);
    DistanceEdit.Parent := Dialog;
    DistanceEdit.SetBounds(250, 50, 122, 26);
    DistanceEdit.Text := FloatToStr(ADistanceAU, FS);

    OKButton := TButton.Create(Dialog);
    OKButton.Parent := Dialog;
    OKButton.SetBounds(194, 112, 84, 30);
    OKButton.Caption := 'OK';
    OKButton.ModalResult := mrOk;
    OKButton.Default := True;

    CancelButton := TButton.Create(Dialog);
    CancelButton.Parent := Dialog;
    CancelButton.SetBounds(288, 112, 84, 30);
    CancelButton.Caption := 'Cancel';
    CancelButton.ModalResult := mrCancel;
    CancelButton.Cancel := True;

    if Dialog.ShowModal <> mrOk then
      Exit;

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

    AHistoryDays := NewHistoryDays;
    ADistanceAU := NewDistanceAU;
    Result := True;
  finally
    Dialog.Free;
  end;
end;

end.
