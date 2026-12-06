# Texture pack (stylized / cartoon) - lookup table (2026-12-05)
Source: `workspace["Texture Pack"]` (user's pack, 417 swatches 9x1x9 at y -74, x 194..366, z 596..776; 405 unique ids). Identified by eye from labelled top-down screenshots.

## How the pack uses them (copy this recipe)
- **Overlay textures (most entries):** part = **SmoothPlastic** in the listed **base colour**; add a `Texture` on each visible face with the id, `StudsPerTileU/V` = **tile**, `Transparency` = **tr** (0.4-0.9: the part colour carries the look, the texture adds the pattern). Recolour freely by changing the PART colour (Texture.Color3 stays white).
- **Opaque icon textures (section E):** tr 0 on base `#5b5d69`; full-colour cartoon icon patterns (props, UI-ish, event decor). Not for architecture.
- **Decals (section F):** gradients and window glass on the `Gradients` / `Windows.Normal` / `Windows.Transparent` models.
- Format: `id | base colour | tile | tr` (id = `rbxassetid://<id>`). Same id with another tint = same pattern recoloured.

## A. Stone, brick, rock (castle walls, floors, cliffs)
| Name | id | base | tile | tr |
|---|---|---|---|---|
| Stone bricks light | 10045324955 | 69665c | 4 | .8 |
| Grey stone bricks | 10025395487 | 9fa1ac | 7 | .5 |
| Plain stone bricks (subtle) | 10025462059 | 5b5d69 | 9 | .6 |
| Castle stone blocks (big) | 10024305553 | 5b5d69 | 8 | .6 |
| Dark stone bricks | 10041114525 | 1b2a35 | 9 | .5 |
| Large stone slabs | 10041022492 | 5b5d69 | 7 | .5 |
| Grey stone slab tiles | 10044678115 | 5b5d69 | 7 | .8 |
| Grey stone paving | 10044626935 | 5b5d69 | 7 | .8 |
| Cracked stone slabs | 10025387812 | 635f62 | 7 | .7 |
| Grey flagstone (crazy paving) | 10041123841 | 1b2a35 | 9 | .5 |
| Cobblestone grey | 10045364320 | 5b5d69 | 9 | .5 |
| Round cobblestones | 10041105953 | 69665c | 9 | .5 |
| Dark cobblestones | 10035903047 | 635f62 | 4 | .55 |
| Gravel / pebble wall | 10024327021 | 635f62 | 5 | .4 |
| Layered slate stone wall | 10041072960 | 5b5d69 | 5 | .5 |
| Rough stone wall | 10041048918 | 5b5d69 | 5 | .7 |
| Mossy green stone wall | 10025439383 | 506d54 | 7 | .5 |
| Mossy dark cobble | 10040727964 | 27462d | 9 | .7 |
| Carved stone frieze border | 10025367980 | 5b5d69 | 7 | .7 |
| Carved temple pillars (dark) | 10041039744 | 1b2a35 | 5 | .4 |
| Metal / stone panels | 10025390145 | 5b5d69 | 7 | .6 |
| Purple stone blocks | 10025332864 | 494160 | 9 | .7 |
| Purple stone bricks | 10024249523 | 494160 | 5 | .5 |
| Hexagon stone tiles (purple) | 10025628307 | 494160 | 9 | .6 |
| Dark rhombus tiles | 10045312212 | 3f3c3e | 4 | .8 |
| Large dark tiles | 6904986063 | 5b5d69 | 9 | .9 |
| Marble veins dark | 10025618174 | 5b5d69 | 9 | .8 |
| Marble tiles light | 10041452342 | 9fa1ac | 12 | .7 |
| Floor tiles large (lavender) | 10045305302 | 9fa1ac | 6 | .7 |
| Concentric square tiles (white) | 10036236958 | f8f8f8 | 9 | .55 |
| Ornate plaster panel | 10025620631 | b9c4b1 | 9 | .8 |
| Plaster smooth beige | 10041054257 | 69665c | 5 | .7 |
| Rose plaster | 10041405362 | 966766 | 6 | .7 |
| Concrete smooth | 10041057971 | 1b2a35 | 5 | .5 |
| Stone smooth grey | 10025666111 | 5b5d69 | 9 | .6 |
| Dark slate cracked | 10044692183 | 1b2a35 | 7 | .8 |
| Basalt dark rock | 10040992600 | 1b2a35 | 7 | .3 |
| Rock strata layered | 10025345457 | 6c584b | 7 | .6 |
| Cracked rock brown | 10025323124 | 6a3909 | 9 | .7 |
| Rock shards (triangles) | 10036012376 | 5a4c42 | 9 | .55 |
| Moon craters | 10051592379 | 5b5d69 | 9 | .6 |
| Amethyst crystal cracks | 10041157861 | 6225d1 | 9 | .5 |
| Red bricks small | 10041088661 | 6c1500 | 2 | .5 |
| Dark red bricks | 10035908130 | 781800 | 4 | .55 |
| Dark red small bricks | 10035919930 | 79331f | 4 | .55 |
| Brown bricks large | 10041070183 | 564236 | 5 | .5 |
| Red cobblestones | 10024243755 | 750000 | 5 | .7 |
| Lime bricks | 6905680883 | a4bd47 | 9 | .9 |
| Brick wall faint (peach) | 6905013112 | cc8e69 | 9 | .9 |
| Red brick faint | 6905081165 | c4281c | 9 | .9 |
| Sandstone flagstones | 10041354809 | aa5500 | 9 | .7 |
| Sandstone carved bricks (gold) | 10025353761 | ffb000 | 7 | .7 |
| Sandstone cliff blocks | 10041018072 | aa5500 | 7 | .5 |
| Sandstone strata waves | 10041025680 | aa5500 | 7 | .5 |
| Cracked sandstone flags | 10024116764 | da8541 | 9 | .5 |
| Carved Aztec sandstone frieze | 10041043263 | a05f35 | 5 | .4 |
| Terracotta Aztec carved | 10041014022 | d5733d | 7 | .5 |
| Orange clay cobbles | 10041109685 | aa5500 | 9 | .5 |
| Terracotta clay (bumpy) | 10045391300 | aa5500 | 4 | .6 |
| Orange cracked earth | 6907468581 | a87456 | 9 | .8 |
| Cracked (orange tint) / (purple faint) | 10023761969 | ce6640 / 5b5d69 | 9 | .8 / .9 |

## B. Roofs, wood, metal
| Name | id | base | tile | tr |
|---|---|---|---|---|
| Roof shingles dark red | 10044641890 | 562424 | 7 | .8 |
| Roof tiles clay red | 10044635393 | 883e3e | 7 | .8 |
| Red roof shingles (scales) | 10024791382 | 750000 | 5 | .7 |
| Blue diamond scales | 10044674459 | 002060 | 7 | .8 |
| Purple diamond scales | 10024453391 | 6225d1 | 6 | .4 |
| Wood planks horizontal | 10045446623 | 694028 | 4 | .6 |
| Wood planks brown | 10024179514 | 6a3909 | 2 | .77 |
| Wood planks | 10024142572 | 6a3909 | 5 | .7 |
| Wood planks dark | 10024137414 | 6a3909 | 5 | .7 |
| Dark wood planks | 10024120805 | 694028 | 7 | .5 |
| Dark grey planks | 6907687983 | 635f62 | 9 | .5 |
| Wood grain plank | 10024132565 | 8d4a0b | 7 | .5 |
| Wood dark grain | 10025670264 | 6a3909 | 9 | .6 |
| Golden wood grain | 10040770306 | ffb000 | 9 | .4 |
| Log wall planks | 10025614907 | 6a3909 | 9 | .8 |
| Light planks (peach) | 10025432101 | da8541 | 7 | .8 |
| Pine planks | 10025453392 | e29b40 | 4 | .8 |
| Light wood / sand stripes | 10041128413 | bc9b5d | 9 | .5 |
| Parquet herringbone | 10025671789 | e29b40 | 9 | .6 |
| Diagonal planks white | 10036227721 | f8f8f8 | 9 | .55 |
| Wooden crate | 10045488203 | d5733d | 9 | .6 |
| Chocolate plaid / wood grid | 6907728500 | 694028 | 2 | .7 |
| Rust brown | 10025368923 | 6a3909 | 7 | .8 |
| Metal studs (diamond plate) | 6905654408 | a3a2a5 | 1 | .4 |
| Chain-link mesh | 6908104607 | a3a2a5 | 2 | .4 |
| Red quilted leather (padded) | 10045575480 | 750000 | 9 | .6 |
| Smooth mud / leather | 10045470555 | 6a3909 | 4 | .6 |

## C. Ground, nature, liquids
| Name | id | base | tile | tr |
|---|---|---|---|---|
| Grass dense | 10025515340 | 1f801d | 9 | .6 |
| Grass | 10039998140 | 1f801d | 9 | .7 |
| Grass blotchy | 10036262708 | 1f801d | 9 | .8 |
| Grass moss blotchy | 10044421665 | 1f801d | 7 | .8 |
| Grass soft | 10044424519 | 1f801d | 7 | .8 |
| Grass noise | 10041161273 | 1f801d | 9 | .7 |
| Grass plain bright | 10041176516 | 1f801d | 9 | .7 |
| Grass (also in Splitting) | 9296857610 | 1f801d | 5 | .6 |
| Grass variants (Splitting) | 10041188931 | 1f801d | 2-9 | .6-.9 |
| Grass bright | 10035664913 | 00ff48 | 4 | .55 |
| Grass with leaf spots | 10039979047 | 1f801d | 9 | .8 |
| Lawn stripes | 10045781847 | 3a7d15 | 2 | .5 |
| Meadow grass | 6907929273 | 3a7d15 | 3 | .9 |
| Moss smooth (olive) | 10024393796 | 3a7d15 | 5 | .7 |
| Moss gradient | 10025295309 | 3a7d15 | 2 | .8 |
| Olive grass weave | 10024876832 | a4bd47 | 12 | .8 |
| Jungle leaf print | 6907739449 | 1f801d | 3 | .9 |
| Jungle leaves faint | 6908266420 | 2c651d | 3 | .9 |
| Green clovers dense | 6907746644 | 1f801d | 3 | .9 |
| Straw / hay weave | 10036077402 | ffb000 | 9 | .55 |
| Straw weave diagonal | 10025187025 | c1be42 | 2 | .7 |
| Dirt / soil dark | 10025630123 | 6a3909 | 9 | .6 |
| Mud rough | 10025616540 | 6a3909 | 9 | .8 |
| Dry cracked mud | 10040988736 | a0844f | 7 | .5 |
| Sand soft yellow | 10041376621 | ffb000 | 6 | .7 |
| Sand light | 10041028281 | ffb000 | 7 | .4 |
| Sand cobbles | 10041363491 | a05f35 | 9 | .7 |
| Sand dunes wavy | 10025528017 | aa5500 | 9 | .8 |
| Sand ripples | 10023879186 | da8541 | 9 | .8 |
| Dune lines | 10023820395 | cc8e69 | 6 | .7 |
| Sand | 10023818856 | cc8e69 | 6 | .7 |
| Sand plain | 10023806000 | cc8e69 | 6 | .7 |
| Wheat / cream smooth | 10035949296 | ffb000 | 9 | .55 |
| Clay / skin smooth | 10041033114 | cc8e69 | 7 | .4 |
| Gold glitter | 10040815884 | ffaa00 | 7 | .5 |
| Orange glitter / sponge | 10040661702 | ffb000 | 5 | .5 |
| Water blue | 10025632766 | 04afec | 9 | .6 |
| Water caustics light | 10025641656 | 04afec | 9 | .6 |
| Pool water caustics | 10023784358 | 0989cf | 6 | .4 |
| Water calm | 10024400052 | 0989cf | 5 | .4 |
| Water ripples | 10024514185 | 0989cf | 5 | .5 |
| Ocean waves | 10025226715 | 0d69ac | 9 | .7 |
| Ice crackle light blue | 10044280909 | 80bbdb | 7 | .7 |
| Snow / ice cracks | 10045680716 | 80bbdb | 9 | .6 |
| Snow plain | 10025636124 | e7e7ec | 9 | .6 |
| Blue ice shards | 10036043211 | 04afec | 7 | .55 |
| Low-poly crystal (blue) | 6904931998 | 04afec | 9 | .8 |
| Green slime / gems | 10025638200 | 00ff00 | 9 | .6 |
| Lava swirl (OPAQUE) | 10044263140 | d57404 | 7 | 0 |
| Lava cracks (OPAQUE) | 10040925431 | d5733d | 9 | 0 |
| Lava rock (OPAQUE) | 10024064281 | ce6640 | 6 | 0 |
| Lava (OPAQUE) | 10023744188 | d5733d | 3 | 0 |
| Blood splatter | 10040709653 | 5b5d69 | 9 | .4 |
| Coal / night specks | 10041510755 | 1b2a35 | 7 | .4 |
| Cheese | 10025476810 | ffb000 | 9 | .8 |

## D. Overlay patterns (fabric, decor, UI-ish; mostly tr .8-.9)
Geometric: Greek-key maze light `10036010217` afddff 9 .55 · Purple greek pattern `10035996914` 6225d1 9 .55 · Purple greek key `10036275872` 6225d1 9 .8 · Purple greek stripes `10025250483` b480ff 9 .7 · Orange greek key `10025264352` da8541 9 .7 · Yellow geometric hexes `10035939254` dcfe00 9 .55 · Pink herringbone rubble `10036028561` be6862 9 .55 · Gold honeycomb `10044690015` ffb000 7 .6 · Yellow honeycomb dense `10051338573` ff9d00 12 .9 · Peach diamond lattice `6907663673` cc8e69 9 .8 · Lavender diamonds `6907659319` 9fa1ac 2 .9 · Lavender argyle `6908102338` 9fa1ac 2 .9 · Dark plaid grid `6907781960` 635f62 2 .8 · Peach waffle grid `6907657603` cc8e69 9 .9 · White crosses `6905695881` c7d4e4 3 .8 · Pink tiny crosses `10025159738` ff98dc 9 .7 · White quilted tiles `6905635138` cacbd1 1 .9 · White lace pebble `6907881590` cdcdcd 3 .8 · Checkerboard `6905003203` a3a2a5 2 .9 · Blue pixel mosaic `10024909750` 04afec 12 .8 · Pink/white concentric circles `6905624163` e0b2d0 / `6905623071` c7d4e4 4 .8 · Light-blue ornate circles `6905613452` afddff 3 .9 · Lavender circles `6905701113` b1a7ff 2 .9 · Yellow circles `6905625323` ffb000 2 .9 · Purple swirl circles `10024866813` b480ff 5 .8 · Polka dots big `6905002341` ff5959 9 .8 · Brown polka dots `6905664198` 564236 3 .9 · Grey stripes `6908036114` / faint `6908036446` 5b5d69 2 .9 · Sage stripes `6905434603` 94be81 3 .9 · Blue zigzag `6907848570` 0989cf 9 .9 · Pink chevron faint `6907840746` 958988 9 .8 · Chevron subtle peach `10025098720` cc8e69 4 .9 · Peach zigzag knit `10023660088` cc8e69 2 .9 · Grey chevron arrows `6908157180` 635f62 9 .8 · Yellow chevrons faint `6905089079` ffb000 / `6908485009` efb838 · Cyan swirls `10024857870` 04afec 5 .8 · Red swirl `10040017866` ff0000 9 .6 · Purple fingerprint swirl `10025046295` 6225d1 9 .7 · Violet swirl `10025139892` 6225d1 9 .8 · Pink swirl `10025018785` ff66cc 4 .7 · Cotton-candy gradient `10023861290` 8c5b9f 9 .8 · Purple bubbles `10025668350` 6225d1 9 .6 · Circuit faded `10025042939` 1f801d 5 .5 · Golden spots `10040522804` ffb000 5 .7
Animal: Leopard spots `10040627713` aa5500 5 .2 · Leopard / lava spots (OPAQUE) `10039994369` d5733d 2 0 · Giraffe `10040643718` ffb000 5 .5 · Giraffe dark (OPAQUE) `10023635072` d5733d 5 0 · Tiger stripes (OPAQUE) `10024839986` e77300 5 0
Plain tints: Purple plain `10044682646` 523f63 · Dark violet `10024323114` 494160 · Lavender `10025200779` b1a7ff · Peach `10025113196` a05f35 · Red rubber `10025079456` c4281c · Dusty pink `6907793947` 957977 · Red `6907680675` c4281c · Crimson `6907753903` 750000 · Cocoa faint `6905014610` 564236 · Red/yellow/salmon gradients `6908420666` 750000 / `6908407217` ffb000 / `6908439963` c4281c (2 .9)
Faint icon overlays (tile 9, tr .9 unless noted): bombs green `7910744101` · bows `7910743993` · cacti `7910744119` · footprints `7910744032` · ghosts `7910744114` · pumpkins `7910744133` · play buttons `7910744124` · gifts `7910744153` · yarn `7910744154` · yarn/bubbles blue `7910744137` · red bombs `7910743969` · red hats `7910743976` · padlocks `7910744001` (5) — all .8 · red stars `10024485365` (6 .5) · X crosses `6905104809` · no-signs `6905011195` · starbursts `6904994697` · sun splats `6905578997` · arrows `6905480772` · hearts `6905111525` · stars `6905012228` · moons `6904995581` · magnets `6905490889` · triangles `6905132580` · bubbles `6905003923` · red petals `6904996589` · arrows grey `6904948564` · targets `6905612747` · padlocks orange `6905498945` · squares `6905014001` · hexagons sage `6905004764` · paws `6904997459` · hands `6904974322` · butterflies `6907863141` · trophies `6905574523` · airplanes `6905510921` · stars yellow `6905005481` · spiders `6904998514` (.6) · cursors `6904975011` · bubble circles `6907877655` · flasks sage `6905602530` · thumbs (green / red tint) `6905520121` · checks `6905065089` · gems blue `6905006220` · faint yellow `6905000073` · puzzle `6905565343` · persons `6905529392` (.8) · sparkles `6905008677` · bats dark `6904999377` (.5) · blobs salmon `6904991735` · cheese blobs `6905590222` · red diagonal `6905559115` · recycle `6905539926` · violet faint `6905009935` · clouds `6905000739` · candies `6904992737` · mushrooms `6907937998` (4) · puzzle hot pink `6907772576` (3) · red faint `6905689283` · warnings `6905554955` · speakers `6905546112` · question marks `6905443426` · plus `6905099163` · keys `6905010416` · snowflakes `6905001580` · gears `6904993762` · anchors `6907963177` (4) · swords tan `6907972924` (.8) · webs `6907954286` · crimson faint `6907979161` · bombs navy `6907994678` (.8) · skulls `6908011002` · horseshoes `6908237765` · bells `6908296048` · red dots `6908398167` (2)

## E. Opaque cartoon icon textures (tr 0, base 5b5d69, tile 9 unless noted)
Topo swirl pink `10052184144` (4.4) · magenta beans `10052181592` · suns `10052091835` · grass tufts `10051900683` · stars `10051779369` (1) · red hats `10052192573` · lavender chevron zigzag `10052089445` · maple leaves `10051904362` · footprints `10051786554` · yellow bombs `10052195023` · circuit green `10052175958` · pink target `10052087218` · white lattice `10051910347` · mushrooms `10051792165` · green bombs `10052197161` · toxic marble swirl `10052172821` · magnets `10052083470` · white rings `10051914020` · flowers `10051794906` · bows & arrows `10052199132` · padlocks `10052168753` · white shards `10052079141` · clovers `10051916633` · warning signs `10051801719` · cacti `10052202291` · green squiggles `10052165667` · mint circles `10052075801` · small honeycomb `10051919317` · speakers `10051804563` · ghosts `10052205711` · lightning squiggles `10052160245` · flames `10052072840` · puzzle `10051921958` · question marks `10051808174` · pumpkins `10052208022` · window panes `10052155174` (4.5) · arrows `10052071076` · person icons `10051924964` · plus signs `10051811154` · peach lattice `10052152744` · concentric arcs (waves) `10052068320` · sparkles `10051928285` · keys `10051814617` · frosted 4-pane window `10051775253` · gifts `10052212621` · star outlines `10052148716` · zigzag white `10052065748` · bats `10051930834` · snowflakes `10051817168` · chevron arrow `10051771444` · yarn balls `10052214938` · red targets `10052062681` · clouds lavender `10051943109` · gears `10051820040` · spider webs `10051768427` · balloons `10052218207` · grey dots `10052138851` · confetti squares `10052060009` · greek key border `10051946218` · hazard stripes `10051822476` · crabs `10051766062` · potion flasks `10052221919` · starbursts red `10052137029` · tiger stripes `10052054503` · greek key stripes `10051949676` · wave stripes blue `10051825369` · black bombs `10051764230` · pink waves `10052134543` · hexagons `10052044165` · window panes 4 `10051952953` · candies `10051827791` · bells `10051762285` · leopard yellow `10052131746` · paw prints `10052041181` · fish `10051957119` · clouds `10051831032` · skulls `10051757745` · giraffe cells `10052112925` · cursor arrows `10052027095` · gems `10051960116` · planets `10051835026` · leaves `10051754839` · coral maze `10052107334` · spiders `10052016927` · check marks `10051965376` · chevrons down `10051841655` · horseshoes `10051752237` · moons `10052104943` · lightning bolts `10052011419` · thumbs down `10051974370` · stripes white `10051843395` (2) · thumbs up / green splats `10051750151` · stars yellow `10052101137` · maze fret `10052008744` · lime leaves `10051984081` · recycle `10051849316` · chevron conveyor `10051747073` · hearts `10052097996` · airplanes `10052003773` · scribble circles `10051987853` · play triangle `10051852457` · crossed swords `10051744939` · paper planes `10052095463` · trophies `10051999152` · butterflies `10051993022` · light bulbs `10051862793` · anchors `10051741071`
Blank / not loading (skip): `10052178550`, `10051777580`, `10052210442`, `10052144712`.

## F. Decals (Gradients / Windows models)
Gradients (base 0989cf, Decal tr .5): radial glow `10024759135` · vertical streak `10024757157` · sky gradient `10024530189` · darker sky gradient `10024526249`.
Windows glass (Decal tr .3-.4, models `Windows.Normal` = opaque glass, `Windows.Transparent` = see-through): `10024588170`, `10024593024`, `10024595107`, `10024597201`, `10024598788` (diagonal reflection streaks).

## Picks for Doom's Castle (stylized)
Walls: Castle stone blocks `10024305553` / Grey stone bricks `10025395487` · Dark stone: Dark stone bricks `10041114525` · Floors: Grey stone paving `10044626935`, Cobblestone `10045364320`, Large stone slabs `10041022492` · Cliff: Rock strata `10025345457`, Basalt `10040992600` · Catacombs: Mossy dark cobble `10040727964`, Round cobblestones `10041105953` · Roofs: Roof shingles dark red `10044641890` / Blue diamond scales `10044674459` · Wood: Wood planks `10024142572`, Log wall `10025614907` · Iron: Metal studs `6905654408`, Chain-link `6908104607` · Throne room floor: Marble tiles `10041452342` · Banners/carpets: Red quilted `10045575480` · Water: Water caustics `10025641656` · Lava/Doom: Lava cracks `10040925431`.
