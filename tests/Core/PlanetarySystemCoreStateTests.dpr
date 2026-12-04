program PlanetarySystemCoreStateTests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  PlanetarySystem.Core.Types in '..\..\src\Core\PlanetarySystem.Core.Types.pas',
  PlanetarySystem.Core.State in '..\..\src\Core\PlanetarySystem.Core.State.pas';

var
  State: TSystemState;
  ErrorText: string;
begin
  State := TSystemState.Create;
  try
    if State.BodyCount <> 0 then
      raise Exception.Create('New state must be empty.');

    State.SetBodyCount(3);

    if State.BodyCount <> 3 then
      raise Exception.Create('BodyCount does not match requested count.');

    if not State.Validate(ErrorText) then
      raise Exception.Create('Valid state rejected: ' + ErrorText);

    SetLength(State.PositionXAU, 2);

    if State.Validate(ErrorText) then
      raise Exception.Create('State with mismatched array lengths was accepted.');

    if ErrorText = '' then
      raise Exception.Create('Validation failure must provide a diagnostic.');

    Writeln('PASS: system state structural validation');
    Readln;
  finally
    State.Free;
  end;
end.
