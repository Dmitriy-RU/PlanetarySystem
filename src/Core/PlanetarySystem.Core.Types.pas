unit PlanetarySystem.Core.Types;

interface

type
  TScalar = Double;

  TDistanceAU = type TScalar;
  TMassSolar = type TScalar;
  TSimulationTimeDays = type TScalar;
  TVelocityAUPerDay = type TScalar;
  TAccelerationAUPerDay2 = type TScalar;

  TBodyId = type UInt64;

  TBodyKind = (
    bkStar,
    bkPlanet,
    bkDwarfPlanet,
    bkNaturalSatellite,
    bkAsteroid,
    bkComet,
    bkOther
  );

  TVector3D = record
    X: TScalar;
    Y: TScalar;
    Z: TScalar;
  end;

const
  GravitationalConstantAU3PerSolarMassDay2: TScalar =
    0.0002959122082855911;

implementation

end.
