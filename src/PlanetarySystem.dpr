program PlanetarySystem;

uses
  Vcl.Forms,
  MainForm in 'MainForm.pas' {Form1},
  SimulationForm in 'SimulationForm.pas',
  PlanetarySystem.Core.Types in 'Core\PlanetarySystem.Core.Types.pas',
  PlanetarySystem.Core.State in 'Core\PlanetarySystem.Core.State.pas',
  PlanetarySystem.UI.TrajectorySettings in 'UI\PlanetarySystem.UI.TrajectorySettings.pas',
  PlanetarySystem.Physics.Events.Encounters in 'Physics\Events\PlanetarySystem.Physics.Events.Encounters.pas',
  PlanetarySystem.Physics.Gravity.Direct in 'Physics\Gravity\PlanetarySystem.Physics.Gravity.Direct.pas',
  PlanetarySystem.Physics.Integrators.Leapfrog in 'Physics\Integrators\PlanetarySystem.Physics.Integrators.Leapfrog.pas',
  PlanetarySystem.Visualization.View2D in 'Visualization\PlanetarySystem.Visualization.View2D.pas',
  PlanetarySystem.Physics.Diagnostics.System in 'Physics\Diagnostics\PlanetarySystem.Physics.Diagnostics.System.pas',
  PlanetarySystem.Physics.Orbits.Elements in 'Physics\Orbits\PlanetarySystem.Physics.Orbits.Elements.pas',
  PlanetarySystem.Simulation.Scenario in 'Simulation\PlanetarySystem.Simulation.Scenario.pas',
  PlanetarySystem.Simulation.ScenarioPersistence in 'Simulation\PlanetarySystem.Simulation.ScenarioPersistence.pas',
  PlanetarySystem.Simulation.InitialState in 'Simulation\PlanetarySystem.Simulation.InitialState.pas',
  PlanetarySystem.Simulation.Engine in 'Simulation\PlanetarySystem.Simulation.Engine.pas',
  PlanetarySystem.Simulation.Events in 'Simulation\PlanetarySystem.Simulation.Events.pas',
  PlanetarySystem.Simulation.Checkpoint in 'Simulation\PlanetarySystem.Simulation.Checkpoint.pas',
  PlanetarySystem.Simulation.Persistence in 'Simulation\PlanetarySystem.Simulation.Persistence.pas',
  PlanetarySystem.Simulation.Trajectories in 'Simulation\PlanetarySystem.Simulation.Trajectories.pas',
  PlanetarySystem.UI.SimulationAuxiliaryForms in 'UI\PlanetarySystem.UI.SimulationAuxiliaryForms.pas',
  PlanetarySystem.Core.NumericFormat in 'Core\PlanetarySystem.Core.NumericFormat.pas',
  PlanetarySystem.Simulation.Catalog in 'Simulation\PlanetarySystem.Simulation.Catalog.pas',
  PlanetarySystem.UI.BodyCatalogForm in 'UI\PlanetarySystem.UI.BodyCatalogForm.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm1, Form1);
  Application.Run;
end.
