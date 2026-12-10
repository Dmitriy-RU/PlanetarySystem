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
  CatalogEntries: array[0..114] of TBodyCatalogEntry = (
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
    (Name:'Halley'; Kind:bkComet; Category:bccSmallBody; MassSolar:1.1E-16; RadiusKm:5.5; SemiMajorAxisAU:17.8; Eccentricity:0.967; InclinationDeg:162.3; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Tethys'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:3.10E-10; RadiusKm:531.1; ParentName:'Saturn'; SemiMajorAxisAU:0.00197; Eccentricity:0.0001; InclinationDeg:1.09; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Dione'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:5.50E-10; RadiusKm:561.4; ParentName:'Saturn'; SemiMajorAxisAU:0.00252; Eccentricity:0.0022; InclinationDeg:0.019; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Iapetus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:9.10E-10; RadiusKm:734.3; ParentName:'Saturn'; SemiMajorAxisAU:0.0238; Eccentricity:0.0283; InclinationDeg:15.47; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Hyperion'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.80E-12; RadiusKm:135.0; ParentName:'Saturn'; SemiMajorAxisAU:0.00993; Eccentricity:0.104; InclinationDeg:0.43; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Phoebe'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:4.20E-12; RadiusKm:106.5; ParentName:'Saturn'; SemiMajorAxisAU:0.0866; Eccentricity:0.163; InclinationDeg:175.2; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Janus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:9.50E-13; RadiusKm:89.2; ParentName:'Saturn'; SemiMajorAxisAU:0.00101; Eccentricity:0.0068; InclinationDeg:0.163; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Epimetheus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.70E-13; RadiusKm:58.2; ParentName:'Saturn'; SemiMajorAxisAU:0.00101; Eccentricity:0.0098; InclinationDeg:0.351; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Prometheus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:8.00E-14; RadiusKm:43.1; ParentName:'Saturn'; SemiMajorAxisAU:0.00094; Eccentricity:0.0022; InclinationDeg:0.008; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Pandora'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:7.00E-14; RadiusKm:40.6; ParentName:'Saturn'; SemiMajorAxisAU:0.00098; Eccentricity:0.0042; InclinationDeg:0.05; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Pan'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.50E-15; RadiusKm:14.0; ParentName:'Saturn'; SemiMajorAxisAU:0.00089; Eccentricity:0.0001; InclinationDeg:0.0; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Atlas'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:3.30E-15; RadiusKm:15.1; ParentName:'Saturn'; SemiMajorAxisAU:0.00093; Eccentricity:0.0012; InclinationDeg:0.003; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Helene'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.30E-15; RadiusKm:18.0; ParentName:'Saturn'; SemiMajorAxisAU:0.00252; Eccentricity:0.005; InclinationDeg:0.2; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Ariel'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:6.80E-10; RadiusKm:578.9; ParentName:'Uranus'; SemiMajorAxisAU:0.00128; Eccentricity:0.0012; InclinationDeg:0.26; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Umbriel'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:5.90E-10; RadiusKm:584.7; ParentName:'Uranus'; SemiMajorAxisAU:0.00178; Eccentricity:0.0039; InclinationDeg:0.13; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Titania'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.77E-9; RadiusKm:788.9; ParentName:'Uranus'; SemiMajorAxisAU:0.00292; Eccentricity:0.0011; InclinationDeg:0.079; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Oberon'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.51E-9; RadiusKm:761.4; ParentName:'Uranus'; SemiMajorAxisAU:0.00390; Eccentricity:0.0014; InclinationDeg:0.068; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Miranda'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:3.30E-11; RadiusKm:235.8; ParentName:'Uranus'; SemiMajorAxisAU:0.00087; Eccentricity:0.0013; InclinationDeg:4.34; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Proteus'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.20E-11; RadiusKm:208.0; ParentName:'Neptune'; SemiMajorAxisAU:0.00079; Eccentricity:0.0005; InclinationDeg:0.04; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Nereid'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.00E-11; RadiusKm:170.0; ParentName:'Neptune'; SemiMajorAxisAU:0.0368; Eccentricity:0.751; InclinationDeg:7.2; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Larissa'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.50E-13; RadiusKm:96.0; ParentName:'Neptune'; SemiMajorAxisAU:0.00049; Eccentricity:0.0014; InclinationDeg:0.2; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Galatea'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.10E-13; RadiusKm:79.0; ParentName:'Neptune'; SemiMajorAxisAU:0.00044; Eccentricity:0.0002; InclinationDeg:0.05; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Despina'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.10E-13; RadiusKm:74.0; ParentName:'Neptune'; SemiMajorAxisAU:0.00035; Eccentricity:0.0004; InclinationDeg:0.07; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Naiad'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:9.50E-14; RadiusKm:29.0; ParentName:'Neptune'; SemiMajorAxisAU:0.00032; Eccentricity:0.0003; InclinationDeg:4.7; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),

    (Name:'Juno'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.34E-12; RadiusKm:117; SemiMajorAxisAU:2.67; Eccentricity:0.257; InclinationDeg:12.98; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Eunomia'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.50E-12; RadiusKm:136; SemiMajorAxisAU:2.64; Eccentricity:0.187; InclinationDeg:11.74; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Psyche'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.16E-11; RadiusKm:113; SemiMajorAxisAU:2.92; Eccentricity:0.134; InclinationDeg:3.10; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Davida'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.90E-11; RadiusKm:151; SemiMajorAxisAU:3.16; Eccentricity:0.188; InclinationDeg:15.94; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Interamnia'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.76E-11; RadiusKm:167; SemiMajorAxisAU:3.06; Eccentricity:0.152; InclinationDeg:17.30; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Sylvia'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:7.50E-12; RadiusKm:140; SemiMajorAxisAU:3.49; Eccentricity:0.086; InclinationDeg:10.86; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Euphrosyne'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:8.50E-12; RadiusKm:130; SemiMajorAxisAU:3.15; Eccentricity:0.223; InclinationDeg:26.30; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Irene'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.80E-12; RadiusKm:76; SemiMajorAxisAU:2.59; Eccentricity:0.167; InclinationDeg:9.12; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Flora'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:4.30E-12; RadiusKm:72; SemiMajorAxisAU:2.20; Eccentricity:0.156; InclinationDeg:5.89; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Iris'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:7.00E-12; RadiusKm:100; SemiMajorAxisAU:2.39; Eccentricity:0.231; InclinationDeg:5.52; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Hebe'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:6.50E-12; RadiusKm:93; SemiMajorAxisAU:2.43; Eccentricity:0.202; InclinationDeg:14.74; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Parthenope'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.00E-12; RadiusKm:77; SemiMajorAxisAU:2.45; Eccentricity:0.099; InclinationDeg:4.63; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Amphitrite'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:6.00E-12; RadiusKm:106; SemiMajorAxisAU:2.55; Eccentricity:0.072; InclinationDeg:6.08; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Gaspra'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.00E-15; RadiusKm:6.1; SemiMajorAxisAU:2.21; Eccentricity:0.174; InclinationDeg:4.10; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Ida'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.10E-14; RadiusKm:15.7; SemiMajorAxisAU:2.86; Eccentricity:0.045; InclinationDeg:1.14; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Mathilde'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:5.00E-14; RadiusKm:26.5; SemiMajorAxisAU:2.65; Eccentricity:0.267; InclinationDeg:6.74; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Lutetia'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:8.50E-13; RadiusKm:49.9; SemiMajorAxisAU:2.44; Eccentricity:0.164; InclinationDeg:3.60; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Itokawa'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.76E-20; RadiusKm:0.165; SemiMajorAxisAU:1.32; Eccentricity:0.280; InclinationDeg:1.62; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Bennu'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.70E-20; RadiusKm:0.246; SemiMajorAxisAU:1.13; Eccentricity:0.204; InclinationDeg:6.03; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Ryugu'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.26E-19; RadiusKm:0.435; SemiMajorAxisAU:1.19; Eccentricity:0.190; InclinationDeg:5.88; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Apophis'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.10E-20; RadiusKm:0.185; SemiMajorAxisAU:0.922; Eccentricity:0.191; InclinationDeg:3.34; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Didymos'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.60E-19; RadiusKm:0.390; SemiMajorAxisAU:1.64; Eccentricity:0.384; InclinationDeg:3.41; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Kleopatra'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.30E-12; RadiusKm:67; SemiMajorAxisAU:2.79; Eccentricity:0.251; InclinationDeg:13.1; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Encke'; Kind:bkComet; Category:bccSmallBody; MassSolar:5.00E-17; RadiusKm:2.4; SemiMajorAxisAU:2.22; Eccentricity:0.848; InclinationDeg:11.8; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Hale-Bopp'; Kind:bkComet; Category:bccSmallBody; MassSolar:5.00E-15; RadiusKm:30; SemiMajorAxisAU:186; Eccentricity:0.995; InclinationDeg:89.4; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'67P/Churyumov-Gerasimenko'; Kind:bkComet; Category:bccSmallBody; MassSolar:5.00E-18; RadiusKm:2.0; SemiMajorAxisAU:3.46; Eccentricity:0.641; InclinationDeg:7.04; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Tempel 1'; Kind:bkComet; Category:bccSmallBody; MassSolar:3.50E-17; RadiusKm:3.0; SemiMajorAxisAU:3.12; Eccentricity:0.517; InclinationDeg:10.5; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Borrelly'; Kind:bkComet; Category:bccSmallBody; MassSolar:1.00E-17; RadiusKm:2.0; SemiMajorAxisAU:3.61; Eccentricity:0.624; InclinationDeg:30.3; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Wild 2'; Kind:bkComet; Category:bccSmallBody; MassSolar:1.50E-17; RadiusKm:2.0; SemiMajorAxisAU:3.45; Eccentricity:0.537; InclinationDeg:3.24; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'C/2014 UN271'; Kind:bkComet; Category:bccSmallBody; MassSolar:5.00E-13; RadiusKm:60; SemiMajorAxisAU:20000; Eccentricity:0.999; InclinationDeg:95.5; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Thalassa'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.80E-13; RadiusKm:40; ParentName:'Neptune'; SemiMajorAxisAU:0.00034; Eccentricity:0.0002; InclinationDeg:0.2; HasOrbit:True; Source:'JPL Planetary Satellite Physical Parameters'),
    (Name:'Puck'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.46E-12; RadiusKm:81; ParentName:'Uranus'; SemiMajorAxisAU:0.00059; Eccentricity:0.0001; InclinationDeg:0.32; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Portia'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:8.50E-13; RadiusKm:67; ParentName:'Uranus'; SemiMajorAxisAU:0.00051; Eccentricity:0.0001; InclinationDeg:0.06; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Juliet'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:8.50E-13; RadiusKm:47; ParentName:'Uranus'; SemiMajorAxisAU:0.00055; Eccentricity:0.0001; InclinationDeg:0.06; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Rosalind'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.25E-13; RadiusKm:36; ParentName:'Uranus'; SemiMajorAxisAU:0.00059; Eccentricity:0.0001; InclinationDeg:0.28; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Belinda'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.80E-13; RadiusKm:45; ParentName:'Uranus'; SemiMajorAxisAU:0.00062; Eccentricity:0.0001; InclinationDeg:0.03; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Cupid'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.00E-15; RadiusKm:9; ParentName:'Uranus'; SemiMajorAxisAU:0.00059; Eccentricity:0.001; InclinationDeg:0.1; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Sao'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.00E-14; RadiusKm:22; ParentName:'Neptune'; SemiMajorAxisAU:0.036; Eccentricity:0.136; InclinationDeg:53.5; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Halimede'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.00E-14; RadiusKm:31; ParentName:'Neptune'; SemiMajorAxisAU:0.037; Eccentricity:0.571; InclinationDeg:134.1; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Psamathe'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:1.00E-14; RadiusKm:20; ParentName:'Neptune'; SemiMajorAxisAU:0.038; Eccentricity:0.45; InclinationDeg:137.4; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Neso'; Kind:bkNaturalSatellite; Category:bccNaturalSatellite; MassSolar:2.00E-14; RadiusKm:30; ParentName:'Neptune'; SemiMajorAxisAU:0.048; Eccentricity:0.571; InclinationDeg:132.0; HasOrbit:True; Source:'Published estimates; approximate physical parameters'),
    (Name:'Steins'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.00E-16; RadiusKm:2.7; SemiMajorAxisAU:2.36; Eccentricity:0.145; InclinationDeg:9.94; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Toutatis'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:2.50E-15; RadiusKm:1.6; SemiMajorAxisAU:2.53; Eccentricity:0.629; InclinationDeg:0.45; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'1999 KW4'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:3.00E-17; RadiusKm:0.66; SemiMajorAxisAU:0.642; Eccentricity:0.688; InclinationDeg:39.4; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'2001 CC21'; Kind:bkAsteroid; Category:bccSmallBody; MassSolar:1.00E-17; RadiusKm:0.35; SemiMajorAxisAU:1.03; Eccentricity:0.22; InclinationDeg:4.8; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters'),
    (Name:'Swift-Tuttle'; Kind:bkComet; Category:bccSmallBody; MassSolar:1.00E-14; RadiusKm:13; SemiMajorAxisAU:26.1; Eccentricity:0.963; InclinationDeg:113.4; HasOrbit:True; Source:'JPL Small-Body Database; approximate physical parameters')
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
