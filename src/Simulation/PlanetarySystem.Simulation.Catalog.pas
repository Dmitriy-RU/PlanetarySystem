unit PlanetarySystem.Simulation.Catalog;

interface

uses
  System.Types,
  PlanetarySystem.Core.Types;

type
  TBodyCatalogCategory = (
    bccStar,
    bccPlanet,
    bccDwarfPlanet,
    bccNaturalSatellite,
    bccSmallBody
  );

  TBodyCatalogEntry = record
    Name: string;
    Kind: TBodyKind;
    Category: TBodyCatalogCategory;
    MassSolar: Double;
    RadiusKm: Double;
    ParentName: string;
    SemiMajorAxisAU: Double;
    Eccentricity: Double;
    InclinationDeg: Double;
    ArgumentPeriapsisDeg: Double;
    TrueAnomalyDeg: Double;
    HasOrbit: Boolean;
    Source: string;
  end;

  TBodyCatalog = class sealed
  public
    class function GetEntries: TArray<TBodyCatalogEntry>; static;
    class function CategoryName(
      const ACategory: TBodyCatalogCategory): string; static;
  end;

implementation

const
  CatalogEntries: array[0..45] of TBodyCatalogEntry = (
    (Name:'Sun'; Kind:bkStar; Category:bccStar; MassSolar:1.0; RadiusKm:695700; HasOrbit:False; Source:'JPL Solar System Dynamics'),
    (Name:'Sirius A'; Kind:bkStar; Category:bccStar; MassSolar:2.063; RadiusKm:1190000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Sirius B'; Kind:bkStar; Category:bccStar; MassSolar:1.018; RadiusKm:5840; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Alpha Centauri A'; Kind:bkStar; Category:bccStar; MassSolar:1.1; RadiusKm:851000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Alpha Centauri B'; Kind:bkStar; Category:bccStar; MassSolar:0.907; RadiusKm:600000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Proxima Centauri'; Kind:bkStar; Category:bccStar; MassSolar:0.1221; RadiusKm:107300; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Barnard''s Star'; Kind:bkStar; Category:bccStar; MassSolar:0.144; RadiusKm:136300; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Vega'; Kind:bkStar; Category:bccStar; MassSolar:2.1; RadiusKm:1640000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Altair'; Kind:bkStar; Category:bccStar; MassSolar:1.79; RadiusKm:1253000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Arcturus'; Kind:bkStar; Category:bccStar; MassSolar:1.08; RadiusKm:17680000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Betelgeuse'; Kind:bkStar; Category:bccStar; MassSolar:16.5; RadiusKm:531000000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Rigel'; Kind:bkStar; Category:bccStar; MassSolar:21.0; RadiusKm:54900000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Polaris'; Kind:bkStar; Category:bccStar; MassSolar:5.4; RadiusKm:26100000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Tau Ceti'; Kind:bkStar; Category:bccStar; MassSolar:0.783; RadiusKm:552000; HasOrbit:False; Source:'Published stellar parameters; approximate'),
    (Name:'Epsilon Eridani'; Kind:bkStar; Category:bccStar; MassSolar:0.82; RadiusKm:511000; HasOrbit:False; Source:'Published stellar parameters; approximate'),

    (Name:'Mercury'; Kind:bkPlanet; Category:bccPlanet; MassSolar:1.6601E-7; RadiusKm:2439.4; SemiMajorAxisAU:0.3871; Eccentricity:0.2056; InclinationDeg:7.005; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Venus'; Kind:bkPlanet; Category:bccPlanet; MassSolar:2.4478E-6; RadiusKm:6051.8; SemiMajorAxisAU:0.7233; Eccentricity:0.0068; InclinationDeg:3.3947; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Earth'; Kind:bkPlanet; Category:bccPlanet; MassSolar:3.0034896E-6; RadiusKm:6371.0084; SemiMajorAxisAU:1.0000174; Eccentricity:0.0167; InclinationDeg:0.00005; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Mars'; Kind:bkPlanet; Category:bccPlanet; MassSolar:3.22715E-7; RadiusKm:3389.50; SemiMajorAxisAU:1.5237; Eccentricity:0.0934; InclinationDeg:1.850; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Jupiter'; Kind:bkPlanet; Category:bccPlanet; MassSolar:9.5458E-4; RadiusKm:69911; SemiMajorAxisAU:5.2028; Eccentricity:0.0489; InclinationDeg:1.303; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Saturn'; Kind:bkPlanet; Category:bccPlanet; MassSolar:2.858E-4; RadiusKm:58232; SemiMajorAxisAU:9.5388; Eccentricity:0.0565; InclinationDeg:2.489; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Uranus'; Kind:bkPlanet; Category:bccPlanet; MassSolar:4.366E-5; RadiusKm:25362; SemiMajorAxisAU:19.191; Eccentricity:0.0463; InclinationDeg:0.773; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Neptune'; Kind:bkPlanet; Category:bccPlanet; MassSolar:5.151E-5; RadiusKm:24622; SemiMajorAxisAU:30.07; Eccentricity:0.0095; InclinationDeg:1.770; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),

    (Name:'Ceres'; Kind:bkDwarfPlanet; Category:bccDwarfPlanet; MassSolar:4.72E-10; RadiusKm:469.7; SemiMajorAxisAU:2.7675; Eccentricity:0.0758; InclinationDeg:10.594; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Pluto'; Kind:bkDwarfPlanet; Category:bccDwarfPlanet; MassSolar:6.55E-9; RadiusKm:1188.3; SemiMajorAxisAU:39.482; Eccentricity:0.2488; InclinationDeg:17.14; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Haumea'; Kind:bkDwarfPlanet; Category:bccDwarfPlanet; MassSolar:2.01E-9; RadiusKm:715; SemiMajorAxisAU:43.13; Eccentricity:0.191; InclinationDeg:28.2; HasOrbit:True; Source:'JPL Planetary Physical Parameters'),
    (Name:'Makemake'; Kind:bkDwarfPlanet; Category:bccDwarfPlanet; MassSolar:2.1E-9; RadiusKm:715; SemiMajorAxisAU:45.43; Eccentricity:0.16; InclinationDeg:29.0; HasOrbit:True; Source:'Published estimates; approximate'),
    (Name:'Eris'; Kind:bkDwarfPlanet; Category:bccDwarfPlanet; MassSolar:8.3E-9; RadiusKm:1163; SemiMajorAxisAU:67.78; Eccentricity:0.44; InclinationDeg:44.0; HasOrbit:True; Source:'Published estimates; approximate'),

    (Name:'Moon'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:3.694E-8; RadiusKm:1737.4; ParentName:'Earth'; SemiMajorAxisAU:0.0025696; Eccentricity:0.0549; InclinationDeg:5.145; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Phobos'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:5.35E-15; RadiusKm:11.08; ParentName:'Mars'; SemiMajorAxisAU:6.27E-5; Eccentricity:0.0151; InclinationDeg:1.08; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Deimos'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.2E-15; RadiusKm:6.2; ParentName:'Mars'; SemiMajorAxisAU:1.57E-4; Eccentricity:0.0002; InclinationDeg:1.79; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Io'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:4.48E-8; RadiusKm:1821.49; ParentName:'Jupiter'; SemiMajorAxisAU:0.002819; Eccentricity:0.0041; InclinationDeg:0.036; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Europa'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.41E-8; RadiusKm:1560.8; ParentName:'Jupiter'; SemiMajorAxisAU:0.004486; Eccentricity:0.009; InclinationDeg:0.466; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Ganymede'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:7.45E-8; RadiusKm:2631.2; ParentName:'Jupiter'; SemiMajorAxisAU:0.007155; Eccentricity:0.0013; InclinationDeg:0.177; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Callisto'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:5.67E-8; RadiusKm:2410.3; ParentName:'Jupiter'; SemiMajorAxisAU:0.012585; Eccentricity:0.0074; InclinationDeg:0.192; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Amalthea'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.24E-12; RadiusKm:83.5; ParentName:'Jupiter'; SemiMajorAxisAU:0.001217; Eccentricity:0.0032; InclinationDeg:0.374; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Mimas'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.89E-9; RadiusKm:198.2; ParentName:'Saturn'; SemiMajorAxisAU:0.00124; Eccentricity:0.0196; InclinationDeg:1.57; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Enceladus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:5.45E-9; RadiusKm:252.1; ParentName:'Saturn'; SemiMajorAxisAU:0.00159; Eccentricity:0.0047; InclinationDeg:0.009; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Titan'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:6.77E-8; RadiusKm:2574.76; ParentName:'Saturn'; SemiMajorAxisAU:0.00817; Eccentricity:0.0288; InclinationDeg:0.348; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Triton'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.08E-8; RadiusKm:1352.6; ParentName:'Neptune'; SemiMajorAxisAU:0.00237; Eccentricity:0.000016; InclinationDeg:156.9; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Rhea'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.25E-8; RadiusKm:763.5; ParentName:'Saturn'; SemiMajorAxisAU:0.00352; Eccentricity:0.001; InclinationDeg:0.35; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),

    (Name:'Vesta'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.30E-10; RadiusKm:262.7; SemiMajorAxisAU:2.361; Eccentricity:0.089; InclinationDeg:7.14; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Pallas'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.03E-10; RadiusKm:256; SemiMajorAxisAU:2.773; Eccentricity:0.231; InclinationDeg:34.84; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Hygiea'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:4.3E-11; RadiusKm:217; SemiMajorAxisAU:3.142; Eccentricity:0.112; InclinationDeg:3.83; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Eros'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.4E-15; RadiusKm:8.4; SemiMajorAxisAU:1.458; Eccentricity:0.223; InclinationDeg:10.83; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Halley'; Kind:bkComet; Category:bccSmallBody; MassSolar:1.1E-16; RadiusKm:5.5; SemiMajorAxisAU:17.8; Eccentricity:0.967; InclinationDeg:162.3; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters')
  );

class function TBodyCatalog.GetEntries: TArray<TBodyCatalogEntry>;
var
  I: Integer;
begin
  SetLength(Result, Length(CatalogEntries));
  for I := 0 to High(CatalogEntries) do
    Result[I] := CatalogEntries[I];
end;

class function TBodyCatalog.CategoryName(
  const ACategory: TBodyCatalogCategory): string;
begin
  case ACategory of
    bccStar: Result := 'Stars';
    bccPlanet: Result := 'Planets';
    bccDwarfPlanet: Result := 'Dwarf planets';
    bccNaturalSatellite: Result := 'Natural satellites';
  else
    Result := 'Small bodies';
  end;
end;

end.
