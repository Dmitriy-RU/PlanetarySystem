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
  System.IniFiles,
  System.Types,
  System.Math;

function SettingsFileName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.ini');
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

procedure RestoreWindowPlacement(AForm: TCustomForm; const AName: string;
  const ADefaultWidth, ADefaultHeight: Integer);
var
  Ini: TIniFile;
  LeftValue, TopValue, WidthValue, HeightValue, StateValue: Integer;
  SavedRect, WorkArea: TRect;
begin
  if not Assigned(AForm) then
    Exit;

  Ini := TIniFile.Create(SettingsFileName);
  try
    LeftValue := Ini.ReadInteger(AName, 'Left', -MaxInt);
    TopValue := Ini.ReadInteger(AName, 'Top', -MaxInt);
    WidthValue := Ini.ReadInteger(AName, 'Width', ADefaultWidth);
    HeightValue := Ini.ReadInteger(AName, 'Height', ADefaultHeight);
    StateValue := Ini.ReadInteger(AName, 'WindowState', Ord(wsNormal));
  finally
    Ini.Free;
  end;

  WidthValue := EnsureRange(WidthValue, 320, 10000);
  HeightValue := EnsureRange(HeightValue, 200, 10000);
  SavedRect := Rect(LeftValue, TopValue,
    LeftValue + WidthValue, TopValue + HeightValue);

  if (LeftValue = -MaxInt) or (TopValue = -MaxInt) or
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

  AForm.SetBounds(LeftValue, TopValue, WidthValue, HeightValue);
  if StateValue = Ord(wsMaximized) then
    AForm.WindowState := wsMaximized
  else
    AForm.WindowState := wsNormal;
end;

procedure SaveWindowPlacement(AForm: TCustomForm; const AName: string);
var
  Ini: TIniFile;
begin
  if not Assigned(AForm) then
    Exit;

  Ini := TIniFile.Create(SettingsFileName);
  try
    if AForm.WindowState = wsNormal then
    begin
      Ini.WriteInteger(AName, 'Left', AForm.Left);
      Ini.WriteInteger(AName, 'Top', AForm.Top);
      Ini.WriteInteger(AName, 'Width', AForm.Width);
      Ini.WriteInteger(AName, 'Height', AForm.Height);
    end;
    Ini.WriteInteger(AName, 'WindowState', Ord(AForm.WindowState));
  finally
    Ini.Free;
  end;
end;

end.
