unit PlanetarySystem.Simulation.ScenarioPersistence;

interface

uses
  PlanetarySystem.Simulation.Scenario;

procedure SaveScenarioToFile(const AScenario: TScenario;
  const AFileName: string);
function LoadScenarioFromFile(const AFileName: string): TScenario;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  Winapi.Windows;

procedure SaveScenarioToFile(const AScenario: TScenario;
  const AFileName: string);
var
  ErrorText, TempFile, JSONText: string;
begin
  if AScenario = nil then
    raise EArgumentNilException.Create('AScenario');
  if Trim(AFileName) = '' then
    raise EArgumentException.Create('AFileName must not be empty.');
  if not AScenario.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid scenario: ' + ErrorText);

  JSONText := AScenario.ToJSON;
  TempFile := AFileName + '.tmp';
  try
    TFile.WriteAllText(TempFile, JSONText, TEncoding.UTF8);
    if not MoveFileEx(PChar(TempFile), PChar(AFileName),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
  finally
    if TFile.Exists(TempFile) then
      TFile.Delete(TempFile);
  end;
end;

function LoadScenarioFromFile(const AFileName: string): TScenario;
var
  JSONText: string;
begin
  if Trim(AFileName) = '' then
    raise EArgumentException.Create('AFileName must not be empty.');
  if not TFile.Exists(AFileName) then
    raise EFileNotFoundException.Create('Scenario file not found: ' + AFileName);
  JSONText := TFile.ReadAllText(AFileName, TEncoding.UTF8);
  Result := TScenario.FromJSON(JSONText);
end;

end.
