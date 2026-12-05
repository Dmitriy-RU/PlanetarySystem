unit PlanetarySystem.UI.WindowPlacement;

interface

uses
  Vcl.Forms;

procedure RestoreWindowPlacement(AForm: TCustomForm; const AName: string;
  const ADefaultWidth, ADefaultHeight: Integer);
procedure SaveWindowPlacement(AForm: TCustomForm; const AName: string);

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.JSON,
  System.Types,
  System.Math;

function SettingsFileName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.json');
end;

function ReadInteger(AObject: TJSONObject; const AName: string;
  const ADefault: Integer): Integer;
var
  Value: TJSONValue;
begin
  Result := ADefault;
  if not Assigned(AObject) then
    Exit;

  Value := AObject.GetValue(AName);
  if Assigned(Value) then
    Result := StrToIntDef(Value.Value, ADefault);
end;

function HasVisibleIntersection(const ARect: TRect): Boolean;
var
  I: Integer;
  WorkArea: TRect;
  VisibleWidth, VisibleHeight: Integer;
begin
  Result := False;
  for I := 0 to Screen.MonitorCount - 1 do
  begin
    WorkArea := Screen.Monitors[I].WorkareaRect;
    VisibleWidth := Min(ARect.Right, WorkArea.Right) -
      Max(ARect.Left, WorkArea.Left);
    VisibleHeight := Min(ARect.Bottom, WorkArea.Bottom) -
      Max(ARect.Top, WorkArea.Top);
    if (VisibleWidth >= 100) and (VisibleHeight >= 80) then
      Exit(True);
  end;
end;

function LoadWindowSettings(const AName: string): TJSONObject;
var
  Root: TJSONValue;
  WindowValue: TJSONValue;
begin
  Result := nil;
  if not TFile.Exists(SettingsFileName) then
    Exit;

  try
    Root := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
    try
      if not (Root is TJSONObject) then
        Exit;
      WindowValue := TJSONObject(Root).GetValue(AName);
      if WindowValue is TJSONObject then
        Result := TJSONObject(WindowValue.Clone);
    finally
      Root.Free;
    end;
  except
    Result.Free;
    Result := nil;
  end;
end;

procedure RestoreWindowPlacement(AForm: TCustomForm; const AName: string;
  const ADefaultWidth, ADefaultHeight: Integer);
var
  Settings: TJSONObject;
  LeftValue, TopValue, WidthValue, HeightValue: Integer;
  StateText: string;
  SavedRect, WorkArea: TRect;
  LeftValueExists, TopValueExists: Boolean;
  V: TJSONValue;
begin
  if not Assigned(AForm) then
    Exit;

  Settings := LoadWindowSettings(AName);
  try
    LeftValueExists := Assigned(Settings) and
      Assigned(Settings.GetValue('Left'));
    TopValueExists := Assigned(Settings) and
      Assigned(Settings.GetValue('Top'));
    LeftValue := ReadInteger(Settings, 'Left', 0);
    TopValue := ReadInteger(Settings, 'Top', 0);
    WidthValue := EnsureRange(
      ReadInteger(Settings, 'Width', ADefaultWidth), 320, 10000);
    HeightValue := EnsureRange(
      ReadInteger(Settings, 'Height', ADefaultHeight), 200, 10000);

    StateText := 'normal';
    if Assigned(Settings) then
    begin
      V := Settings.GetValue('WindowState');
      if Assigned(V) then
        StateText := V.Value;
    end;

    SavedRect := Rect(LeftValue, TopValue,
      LeftValue + WidthValue, TopValue + HeightValue);
    if not (LeftValueExists and TopValueExists) or
       not HasVisibleIntersection(SavedRect) then
    begin
      WorkArea := Screen.PrimaryMonitor.WorkareaRect;
      WidthValue := Min(WidthValue, WorkArea.Right - WorkArea.Left);
      HeightValue := Min(HeightValue, WorkArea.Bottom - WorkArea.Top);
      LeftValue := WorkArea.Left +
        (WorkArea.Right - WorkArea.Left - WidthValue) div 2;
      TopValue := WorkArea.Top +
        (WorkArea.Bottom - WorkArea.Top - HeightValue) div 2;
    end;

    AForm.WindowState := wsNormal;
    AForm.SetBounds(LeftValue, TopValue, WidthValue, HeightValue);
    if SameText(StateText, 'maximized') then
      AForm.WindowState := wsMaximized;
  finally
    Settings.Free;
  end;
end;

procedure SaveWindowPlacement(AForm: TCustomForm; const AName: string);
var
  RootValue: TJSONValue;
  Root, WindowSettings: TJSONObject;
  ExistingPair: TJSONPair;
  StateText: string;
begin
  if not Assigned(AForm) then
    Exit;

  Root := nil;
  if TFile.Exists(SettingsFileName) then
  begin
    try
      RootValue := TJSONObject.ParseJSONValue(
        TFile.ReadAllText(SettingsFileName, TEncoding.UTF8));
      if RootValue is TJSONObject then
        Root := TJSONObject(RootValue)
      else
        RootValue.Free;
    except
      Root := nil;
    end;
  end;
  if not Assigned(Root) then
    Root := TJSONObject.Create;

  try
    WindowSettings := TJSONObject.Create;
    ExistingPair := Root.RemovePair(AName);
    if Assigned(ExistingPair) then
    begin
      WindowSettings.Free;
      WindowSettings := TJSONObject(ExistingPair.JsonValue.Clone);
      ExistingPair.Free;
    end;

    if AForm.WindowState = wsNormal then
    begin
      ExistingPair := WindowSettings.RemovePair('Left');
      ExistingPair.Free;
      ExistingPair := WindowSettings.RemovePair('Top');
      ExistingPair.Free;
      ExistingPair := WindowSettings.RemovePair('Width');
      ExistingPair.Free;
      ExistingPair := WindowSettings.RemovePair('Height');
      ExistingPair.Free;
      WindowSettings.AddPair('Left', TJSONNumber.Create(AForm.Left));
      WindowSettings.AddPair('Top', TJSONNumber.Create(AForm.Top));
      WindowSettings.AddPair('Width', TJSONNumber.Create(AForm.Width));
      WindowSettings.AddPair('Height', TJSONNumber.Create(AForm.Height));
    end;

    ExistingPair := WindowSettings.RemovePair('WindowState');
    ExistingPair.Free;
    if AForm.WindowState = wsMaximized then
      StateText := 'maximized'
    else
      StateText := 'normal';
    WindowSettings.AddPair('WindowState', StateText);

    Root.AddPair(AName, WindowSettings);
    TFile.WriteAllText(SettingsFileName, Root.Format(2), TEncoding.UTF8);
  finally
    Root.Free;
  end;
end;

end.
