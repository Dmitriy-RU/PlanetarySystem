program PlanetarySystem;

uses
  Vcl.Forms,
  MainForm in 'MainForm.pas' {Form1},
  PlanetarySystem.Core.Types in 'Core\PlanetarySystem.Core.Types.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
