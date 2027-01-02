# Architecture

The game lives in [`godot/`](../godot), a Godot 4.8 project. Platform
decisions: [decisions/001](decisions/001-godot-for-web-and-ios.md).

```
godot/
  sim/      simulation: no nodes, no input, no rendering
            planet.gd   tiles on a subdivided icosahedron (10·f²+2 tiles,
                        12 pentagons, the rest hexagons), terrain from a seed
            sites.gd  where exactly a house, a flag or a road stands around
            the middle of its tile, and what neighbours do to each other;
            roadworks.gd  roads drawn with a finger: the simulation still
            counts in tiles, only places are free; a road's wear makes it a trail,
            dirt road, cobbles or paving, each faster than the one before
            pathways.gd  where roads go: shortest way, short cuts, never over poison
            porters.gd  the carriers, who bring wares all the way
            land.gd   no building on water, forest or rock; cutters, quarries
            and mines clear around them, mushrooms grow back very slowly
            grove.gd  the mushroom gardener, his bed and what he has planted
            economy.gd  flags, roads, carriers, builders, construction sites,
                        production, ware routing, damage
            craft.gd    who can do what: lessons, practice, idle workshops
            needs.gd    meals of water and food, and what a shortage does
            people.gd   the glimmers as a resource: free, learning, trained
            shipwright.gd the steps in which Bob's ship is rebuilt
            upkeep.gd   repair and tear down
            forge.gd    what metal does for a watch post
            power.gd    the reactor and where its power goes
            combat.gd   Rauscher waves, their walk, watch posts shooting
            conquest.gd the other planet: towers, shells, ships, landings
  puzzles/  the machines and minigames that teach a building (see "Puzzles" below)
  levels/   level_<n>.json: planet, start stock and buildings, allowed
            buildings, goal, wave timetable
  game/     level.gd (loads a level, runs Economy, Combat
            and Conquest, win/loss),
            demo_level.gd (the M0 demo, also the menu background),
            names.gd (names and problems), lang.gd and german.json (the
            German option), progress.gd (local save),
            ideas.gd and meetings.gd (the decisions that shape a village),
            tutorial.gd (what the guides share), first_guide.gd (level 1),
            wave_guide.gd (level 2), war_guide.gd (level 3)
  scenes/   what you can see: main.gd (menu and level switch),
            globe.gd (input, camera and the flight between planets) with its
            two kinds planet_view.gd (home, runs the clock) and foe_view.gd
            (the other planet), fort_panel.gd; stage.gd (light, shadows,
            quality steps), planet_marks.gd (reach, attack path, ghost, tap ripples),
            backdrop.gd (sky, stars, moons), iris.gd (screen change),
            sideways.gd (stops the game on an upright phone),
            hand.gd (the finger that moves and turns a house before it is
            built, or draws a road; globe.gd asks it first),
            game_ui.gd (HUD, guide, notices) with phone_ui.gd and phone_panel.gd
            (the same on a phone, see art-style.md), side_panel.gd (build menu and
            building info), ship_box.gd (rebuilding the ship), cards.gd (intro, pause, result), ui_kit.gd and
            icon_art.gd, icon_tech.gd (look, see art-style.md), choice_box.gd
            (one of a few things with advantage and price), sfx.gd (sounds: computed ones and
            the takes in sounds/, written by tools/sounds/make.py),
            opening.gd (the film before level 1), coach.gd (Bob's tips and the
            pointing hand), music.gd (which music, when and how loud)
  music/    the pieces as .ogg, written by tools/music/compose.py
  world/    the 3D world, only reads the simulation:
            sculpt.gd (builds meshes from round shapes), paint.gd,
            materials.gd, grain.gd and grain/*.png (surfaces, written by
            tools/textures/make.py); ground.gd, plants.gd, flora.gd,
            plant_field.gd (only the plants in sight), roads.gd, warm_up.gd;
            wildlife.gd and herd.gd (the animals of the woods);
            lakes.gd (the water); houses.gd, farmstead.gd, creatures.gd, crowd.gd (many figures in one draw),
            folk.gd (natives, suits, arms, tools), bob.gd (Bob and his body),
            idlers.gd (who has no work: free Glimmers, builders, cleaners and
            carriers meet on free meadows) and pranks.gd (what they get up to there),
            newcomers.gd (who comes out of a mushroom house, is bored beside it
            or walks to a new job),
            teacher.gd (Bob in the village and his lessons), settlement.gd (keeps it all in step
            with the economy), village.gd (gardens and solar fields),
            sky_planet.gd (a planet seen in the sky) with foe_planet.gd and
            home_planet.gd; battlefield.gd (towers, shells, ships, soldiers),
            warfront.gd (camps and squads), bouts.gd (warriors at the walls and on
            the way), fizzers.gd and raiders.gd (who attacks), moves.gd (the blows and
            parries of all of them), cast.gd (who is who from picture to picture),
            fallen.gd (how the beaten fall and melt); arsenal.gd (cannons and ships at home), foundry.gd and industry.gd
            (metal, uranium, reactor: models and movement), effects.gd, style.gd (how a
            village looks that follows a way) and ways.gd (how it builds),
            welcome.gd, friend.gd; for the film rocket.gd, blast.gd (fire,
            smoke, debris); wreck.gd (Bob's ship afterwards)
  tests/    headless test runner
  films/    the opening film as a video, made by tools/film/make.sh; not in the pack
  page/     the page around the game: loading picture, start script (boot.js)
  tools/    export_web.sh, shot_level.gd, icon_sheet.gd, folk_sheet.gd,
            model_sheet.gd, prank_sheet.gd, fight_sheet.gd, wildlife_sheet.gd and
            herd_sheet.gd (screenshots)
```

## Puzzles

What the village knows is kept for every level in `Progress.researched`, by
building type. There are two ways to learn:

**Machines at the building site** (level 1: pump, sawmill, quarry, watch post;
`puzzles/workpieces.gd`, `puzzles/works/`). Nothing is locked in the build
menu. The house is placed and grows to `Craft.HOLD`; then its machine is
missing (`Economy.unknown`, set by `Level.research`). A tap on the site opens
`scenes/work_screen.gd`: the camera dives down (`scenes/close_up.gd`), the clock
waits, and parts are dragged into place beside the real house. A `Workpiece`
has one gesture, answers at once, cannot be lost and gives free help, step by step up to the solution. It has to
be solved: until then the house stays a building site. What the
glimmers have always done (house, cutter, racks, lodge) is in `Puzzles.FREE`.

**Ages** (`sim/practice.gd`, `puzzles/works/masterpiece.gd`). Every ware the
village makes is practice (`produced` of its workshops, per level). With enough
of it the researchers' hut (`lab`) opens a masterpiece: pipes, gears and mirrors
in one machine, on the same screen as the workpieces. It opens the age for every
house in every level. `Economy.next_age` is the age the hut works on, 0 where
the level has nothing for it (`Practice.WANTS`) or nobody asks (tests, demo).
The keys in `Progress.researched` are still those of the old puzzles
(`Puzzles.AGES`), so old saves keep their ages.

**Puzzles of the workshop** for the buildings of later levels.
`puzzles/puzzles.gd` lists the thirteen, what each researches
and from which level it opens. `Level.locked` holds what still waits in the
running level. A kind (`puzzles/kinds/`) only knows board units and draws with
`brush.gd`; `puzzle.gd` fits it to the screen and `scenes/puzzle_screen.gd` is
the frame around it. A hint costs planks from the store and is refused if the
level could not be finished without them.

`scenes/knowledge_map.gd` draws all of it as the threads of a mushroom under the
village, one layer of earth for each age; `scenes/map_screen.gd` is the frame
with the card. It opens from the menu, where everything learned can be played
again, and after a machine was finished.

The tasks are not searched for on the phone: `tools/puzzles/make_bank.js`
writes `puzzles/bank.json`, each task proven solvable by the rules in
`rules.js` (`node tools/puzzles/verify.js`), and `tests/test_puzzles.gd` solves
every one of them again with the game's own rules.

## Simulation

`Economy` is stepped at a fixed 0.1 s tick and never reads the clock or
input, so a run is repeatable (`test_runs_are_deterministic`).

- **Flags and roads.** Flags keep one free tile between them. A road is a
  chain of neighbouring tiles from one flag to another; tiles in between
  belong to the road.
- **Carriers** (`sim/porters.gd`) are not bound to a road. Each takes one ware
  from where it waits all the way to the building it is for, so a single one
  keeps a village going, slowly. Whoever is free goes for the ware that is most
  worth it: how long it has waited, whether somebody needs it, how far it is.
  Without work they walk home to the ship.
- **Wares.** A ware knows the building it is for. The way there is the shortest
  route (Dijkstra over the flag graph, road length in tiles). If roads change
  meanwhile, the carrier finds a new way at the next flag.
- **Where roads go** (`sim/pathways.gd`). A new flag is joined to the ship by the
  best way: a step along a road that is there costs 2, a new one 3, joining a
  road between its flags 2 more (`Roadworks.split` puts a flag there). So a house
  right beside a road joins it on the spot, and roads may cross.
- **Short cuts.** Once a second one house is looked at, if anything has changed:
  where the roads to the ship or a neighbour are a long way round, a short cut
  is laid, except where the player has taken a road away (`Economy.unwanted`).
- **Poison.** No road leads over poisoned ground. One that gets poisoned is given
  up and its houses are joined another way, or once the ground is clean. The
  ring right around the ship never gets poisoned, since all roads start there.
- **Long roads** get a flag every two tiles (`LEG`), where others can join.
- **Requests.** A building lists the wares it still wants. New products go
  to the nearest building that wants them: sites of producers first, then
  other sites, then working buildings, else
  to the capsule (the store). The capsule sends stock to whoever asks.
- **Construction.** A builder walks from the capsule along the roads to the
  site. Once he is there and every material has arrived, the building grows
  over its build time and then starts working.

- **First things first.** Until a woodcutter and a sawmill stand, planks go there
  before anywhere else. A carrier takes what a building waits for before what
  goes to the store. A workshop rests while the store is full of its ware
  (`FULL`), so nobody blocks the roads with things that are not needed.

## Where to build, the next step and the logbook

- What a workshop brings is `Sites.share`: the ground in reach when it was
  built (`Sites.ground`; a garden wants free meadow) times its neighbours. The
  build menu shows the forecast; the beam of light marks only the first house.
- `game/objective.gd` names the next step for the bar under the stock.
- `game/notes.gd` holds Bob's logbook pages, read from the book button.
- With nothing left but waiting, time runs faster after a while.
- The council meets after a level is won, never during it.
- No trees: giant mushrooms are the forest and, dried, the timber.

## Water, food and glimmers (v0.9)

- **Lakes** are a terrain (`Planet.Terrain.LAKE`). A level's `lake` says how many
  steps away from the capsule it is dug (`DemoLevel.add_lake`).
- **Needs** takes one water and one food from the store every 24 s. If one of them
  is missing, `Economy.vigor` drops to a half, which slows everything that walks
  or works. Nothing dies, and the last two of each are kept from the workshops.
- **People** counts the glimmers without a job. A finished building takes one, who
  learns for 6 s (`skill` of the building, 0 to 1) before it works. Ships take a
  whole crew. After a good meal new ones come, as long as there is room.
- **Lessons.** `Economy.known` counts how often each type was finished. The first
  one in a level with `natives` is built by Bob (`Teacher` in the view), each
  later one goes up faster (`Craft.practice`).
- **Shipwright** is the goal of level 1 (`"type": "ship"`): each entry of `ship`
  is one step with its material. It opens once the buildings of the goal stand, so
  nobody can spend the planks that the sawmill needs.

## Metal and energy (v0.10)

- **Metal** comes from ore (`mine`, then `smelter`). Cannons, shipyards and all
  buildings of the uranium chain cost some.
- **Forge** fits a watch post for good with a steel coat (`plate`: twice the hit
  points, slower) or a twin barrel (`twin`: twice as fast, fewer hit points).
- **Armour.** `heavy` out of a wave's `count` are slower, stand and hit
  twice as much, and a shot without metal only dents them (`Combat.DENT`).
- **Uranium** is dug at a `VEIN`. `vein` in the level is either how many tiles from
  the ship it lies (`DemoLevel.add_vein`) or its place as `[right, ahead, up]`. The `enricher` turns it into fuel rods.
- **Power** runs after `Economy`. A rod burns for 40 s, and the reactor's `use`
  says where the power goes: `works` (`Economy.current`), `cannons`
  (`Conquest.charge`) or `field` (`Economy.screen`). A reactor that is shot down
  hurts everything within two tiles; one that is torn down does not.
- **Hard shields** (`hard` in a fort) break only while cannons have power.

## Combat (M1)

`Combat` runs right after `Economy` in the same tick and is just as
deterministic (`test_combat_is_deterministic`).

- **Waves.** A level lists waves as `{at, count, heavy}`. They land in pods on the
  walkable tile farthest (in steps) from the capsule; a pod needs 3 s. From a chapter
  with `"scouts": true` on, `sim/scouts.gd` picks a place before every wave: one on
  each of six sides, without the last two, and of those the one whose way meets
  the fewest warriors.
- **Meetings on the way** (`sim/skirmish.gd`). Warriors and squads stop and fight
  a Fizzer they meet. Carriers and builders who stay next to one fall, and a free
  Glimmer takes over; the last few always get away (`Skirmish.FEWEST`).
- **Rauscher** walk over free tiles (roads and flags are free, buildings
  are not) to the nearest watch post or to the ship (`Combat.PRIZES`), then hit
  it (1 damage per second). Houses in between are left alone; they fall with the
  land of their post. Whoever finds no way to a prize takes the nearest building. A building in the way makes them think again, so
  a crater wall either sends them round or is attacked itself.
- **Shooting.** A finished watch post with a trained guard hits the nearest Rauscher within
  3 tiles every 1.2 s; the capsule does the same, weaker (2 tiles, 2 s). A
  Rauscher takes 3 hits.
- **Frost** (`sim/frost.gd`, only where a level has `"frost"`). The ship, stoves
  and heat wells warm tiles around them; houses need warm ground, and one that
  gets cold rests. `Planet.frozen` holds the water under ice: it stays `LAKE`
  in `terrain` but can be walked on, and thaws into a moat. Groups of Glimmers
  in the ice join once their tile is warm. `Economy.thaws` counts up with every
  change, for whoever caches ways or places. `world/snow.gd` keeps the snow as
  one small picture of the planet that the shaders of ground, water and plants
  read, so a thaw rebuilds no mesh. A heat well stands on the hot spring itself,
  as a bridge stands on its river. Level 4 uses it.
- **Cold towers** are camps with a `"cold"` radius: no fire warms the ground
  around them (`Frost.cursed()`), waves with `"towers": true` come out of them by
  turns, and a taken one is a watch post that warms. The one marked `"last"`
  can only be attacked once the others are taken (`Army.next_camp()`).
- **Captain** (`sim/captain.gd`, only where a level has `"captain"`). Walks with
  one squad at a time and gives it an order: storm (fast and hard, then out of
  breath) or hold. `Army` asks it for factors on force, hurt and pace, and a
  level can be won without ever giving an order. `scenes/captain_bar.gd` has the
  buttons, `world/warfront.gd` the banner.
- **Garrisons** (`sim/garrison.gd`). Warriors walk from the ship to the posts by
  themselves until each has the strength the player wants (`want()`), and two
  stay behind as a reserve. At the walls each warrior outside takes on one
  Fizzer (`enemy["duel"]` is his rank, -1 while it waits). A post with more
  than one at its walls gets help from posts within `HELP` tiles, whose men go
  home afterwards. With `set_promoting()` carriers bring metal to a post: one
  bar, one rank, the last rank only with power. `world/bouts.gd` draws them.
- **Shelter.** Warriors who hold a post take less the stronger it is (`Garrison.shelter`):
  stage, steel coat, thick walls and the force field all count.
- **Falling.** At 0 hit points a building is destroyed: its tile is free
  again and wares on their way go to the capsule. If the capsule falls the
  level is lost.

- **Calling a wave** (`call_next_wave`) lands it at once, moves the later
  ones up by the same time and pays one plank and one stone per 15 s skipped
  (at most 4 each). Only while no Rauscher are on the planet.
- `attack_path()` is the walk the next wave would take right now.

## Conquest (v0.5)

`Conquest` exists in levels that have a `conquest` block and runs after
`Combat` in the same tick, just as repeatable.

- **Towers** form a tree (`after`): a tower can be attacked once one it
  depends on is captured. The keep is the last one; capturing it wins.
- **Cannons** at home fire by themselves at the target the player tapped, one
  stone per shell. A shell flies 2.4 s and takes one point off the shield. A
  captured tower fires along, without stone.
- **Ships.** A shipyard turns three planks into a ship with three free Glimmer and
  keeps two ready. Landing needs a broken shield; all ready ships go at once.
- **The fight** is decided by numbers on both sides over time. Survivors stay
  as the garrison.
- **Home goes on** all the while: waves land and buildings fall as usual.
- **Rewards.** A won level can name a `reward`. `Progress.perks()` collects
  them and `Level.load_level(n, perks)` applies them, so every level stays
  playable on its own.

Only one of the two views is active. The other one is hidden and does not
draw; the simulation belongs to the level, not to a view.

## Levels, stars and dead ends

A level's JSON also holds `par` (seconds for the third star), `frugal` or
`losses` (the second star), `after` (which types have to be placed before
another) and `briefing` (picture cards of the intro). `Level.is_stuck()` tells
when a build goal is out of reach for good; it counts everything on the way
and every refund, so it never says so while there is a way out.

## Decisions

Once per level, when its JSON's `council` says so (`built`, `waves` or `forts`),
the glimmers hold a council: three ideas, one for each way (craft, guard, star).
`Level.decision()` tells the interface that an answer is due, `Level.choose(id)`
gives it. `Ideas.apply()` only turns values of the simulation (speeds, reach,
crews), so an idea needs no code of its own elsewhere. Levels 2 and 3 also have
a `meeting` with two answers (`meetings.gd`).

`Progress` keeps the choice of every level that was won. A level starts with the
choices of the levels before it, so playing one again changes the village. The
way with the most votes (`Ideas.main_way`) decides the look: `Style.COATS` swaps
colours while `Sculpt` builds a mesh, `Style.adorn` and `Style.plot` add things,
and `Ways` (world/ways.gd) builds the roofs, turrets and tops of each way.

Every idea and answer has a price next to its advantage (`text` and `but`), and
both are applied in the same place, `Ideas.apply()` and `Meetings.apply()`.

No choice may be a wrong one: `test_every_mix_wins_level_three` plays them all.

## The crater

A level with `crashed` in its JSON (level 1, also the menu) starts in the crater
of Bob's ship. Only the view knows: `PlanetGround` lifts and lowers whole rings
of tiles round the capsule (`CRASH`), so houses still stand level, and writes the
change into UV2. The film turns it on with the shader value `dug`
(`PlanetView.show_crater`), `Flora` swaps meadow for debris. The ship is one
model everywhere: `Rocket` in the film, `Wreck.body` in the crater,
`Wreck.mended` in later levels.

`contour.gdshader` draws a dark line round everything made with `Sculpt`, as a
second pass; `Stage` drops it on slow devices together with the insects.

## Music

`tools/music/compose.py` writes every piece from notes, no samples. The files
are not in the .pck: the web page fetches them one by one after the first tap,
so they do not delay the start (`router.py` serves only those names). The page
also plays them (`page/music.js`): the browser unpacks a piece beside the page's
own thread, while the engine unpacks it in one go and stops the picture. The
engine only steps in where the browser does not know the format.

## Player commands

`Economy.build_with_road(type, tile)` picks the building's flag (an
existing flag next to it first) and links a new flag to the nearest flag
by road; `site_problem()` says why a tile does not work, in words the
build menu shows. `road_to(flag, tile)` draws a road from a flag to another
flag or to a free tile, which then gets a new flag. `Upkeep.repair` heals a
building for up to 3 stones once it has not been hit for 3 s;
`Upkeep.demolish` gives a site's full material back, half of a finished one's.

## View

The view only reads the simulation and never changes it. `Settlement`
remembers the last two ticks and draws figures in between, so they walk
smoothly although the simulation runs at 10 Hz. Figures, plants and parts of
one kind share a `MultiMesh`, which keeps the number of draw calls low.
`PlanetGround` is one mesh finer than the tile grid; height and colour blend
between tiles, and `height_at()` puts everything on it.
`Stage` draws no more than 1.7 million pixels, measures the frame time and takes
the quality down in steps (a little sharpness and grass first, shadows last) when
a device is too slow. If the last step does not help either, the full picture
comes back: a phone that saves power never draws more than 30 a second.

`Pace` spares the battery. It draws as many pictures as the screen shows while the
player touches it, the camera moves or the film runs, and 30 a second from 3 s
after the last touch (`Engine.max_fps`). `Stage` does not measure meanwhile. Under a
card that stops the clock (pause, chapter, logbook and so on) one picture a second is drawn, and under a puzzle or the
map of what the village knows the 3D world is off.

What keeps the picture from stopping:

- `PlantField` sorts the plants by 96 parts of the planet; only those in front of
  the horizon and beside no edge of the screen are drawn.
- `WarmUp` shows every look once inside the planet, because the browser prepares
  a look when it is first drawn. A new shader belongs into its list.
- The iris opens only when the houses have their meshes (`Crowd.is_dressed`).
- `Sfx` computes its sounds in pieces of 1.5 ms per picture.
- Nothing may switch the sun's shadow or the 3D scale of 1.0 on or off in mid
  game: every shader would be prepared anew.

The game is played sideways. On an upright phone the page asks to turn it
(`#turn` in `page/shell.html`) and `sideways.gd` pauses the tree by the same rule.

The engine is only started once the phone is held sideways (`page/boot.js`):
building the first planet blocks the page, and a phone turned during it stays
blank. The canvas reaches under the notch (`viewport-fit=cover`); words and
buttons are kept clear of it by `scenes/safe_root.gd`, the root of every
interface layer (`UiKit.layer_root()`), which reads the CSS safe area.

Drag turns
the planet like a grabbed globe: the point under the finger follows it,
measured with camera rays so pixel density does not change the speed, at
most 0.12 rad per event, and not at all after a pinch until every finger
is lifted. Wheel and pinch zoom. A press that moves less than 14 px is a
tap: a ray from the camera hits the sphere and the nearest tile centre is
the tile (`tile_at`). Rauscher come down in pods with a flame, shots are
short glowing beams, working buildings puff smoke, fallen ones leave
rubble and hurt ones show a hit-point bar.

The 2D interface is laid out for 1280×720. `UiKit.fit()` raises the root
window's `content_scale_factor` when the window is short in points (a phone
in landscape is about 390), so text stays at least 0.9 points per design
pixel.

## The border

`sim/territory.gd`: houses may only stand inside the border (levels with
`"border": <radius>`). Bob's ship holds that circle, every watch post with a
guard holds `POST_RADIUS` tiles more, and loses them when it falls. What stands
there already stays. `PlanetMarks.show_border()` draws the edge as amber posts.
Level 1 asks for a watch post and ends with a small raid (`goal.raid`).

## Warriors and Fizzer camps

`sim/army.gd` (levels with `"camps"`): a barracks drills free Glimmers as
swordfighters or archers (1 food, 1 metal). `Army.BEATS` says who has the upper
hand; archers also shoot along from behind, and shields stop their arrows. War
engines (`Army.ENGINES`) need their key in `Progress.researched` and a level that names them in `"engines"`. The player taps a camp (`scenes/camp_panel.gd`), chooses a squad and the
fight runs by itself; guards from posts within `NEAR` tiles can go along. A
fallen camp gives loot, makes the waves smaller, and its tower becomes a watch
post held by guards of the squad or by one of the attackers.
`world/warfront.gd` draws camps and squads.

**Raids** (`sim/raids.gd`): with `"raids": seconds` in the level and `"raid":
{count, heavy}` in a chapter, camps send parties by turns to the post that is
easiest to take. A post that falls to them becomes a camp marked `"stolen"`. It can
be won back, but counts for no goal (`Army.goal_camps`, `Army.camps_left()`), and
raiders belong to no wave (`Combat._wave_here()`). `sim/fords.gd` finds where a
bridge has to go to reach a camp behind a river, like the third one in level 2.

## Info, upgrades and units

The side panel tells what a house is for. A workshop (anything with an output)
can be paused (`b["paused"]`) and upgraded once in one of two directions
(`sim/upgrades.gd`: speed against toughness). Watch posts keep their fittings.
`scenes/unit_panel.gd` is the panel for whoever walks: carrier, builder, squad
(which can be called back) or Fizzer.

## Chapters and kept runs

Levels 2 and 3 are told in five chapters (`chapters` in the level file); what
is still open is worked out by `game/chapters.gd`, and waves can be called
early only in the last one. Such a run is kept every few seconds and when the page is left
(`game/snapshot.gd`: all script variables of the simulation, onto a freshly
loaded level; a changed level file drops the save). "Restart" forgets it.
Fighting tests run on single fights in `tests/fixtures/`;
`tests/chapter_player.gd` plays the real levels and checks they can be won and
take at least 30 minutes.

## Introducing what is new

Everything a level brings that no level before it had gets one or two sentences
in `game/novelties.gd`: with the card of its chapter, or on a card of its own
when it turns up (`scenes/novelty_news.gd`; on a phone always on its own). Each
is told once per save (`Progress.seen`) and not at all if the player has built
it already. A new building without an introduction fails `tests/test_novelties.gd`;
enemies, goods and rules need an entry just the same, but no test can tell.

## Ground beyond the border

Levels 3 and 5 put what they need outside the first border, so the player has to
make do until the land grows. `Planet.ore` names the only rocks with ore (empty:
every rock has some); a camp with `"ore": true` gets them behind its post, they
never run out, and quarries leave them alone. In the land of the Inkcaps they open
with the post, after `Inkfolk.WELCOME` gifts or with the pact.
`Tutorial.out_of_reach` finds out whether the village gets there, `towards` where
the next watch post should lead, and `Objective` puts it into words.

## The Inkcaps (level 5)

`sim/inkfolk.gd` (`eco.ink`, null elsewhere) runs a second village. It has no
economy: it grows by plan, one post every 260 s, and its posts are camps of the
`Army`, so squads, captain and garrisons work against it unchanged.

- **Anger** (0 to 100) goes up with every felled tile and every squad sent
  against them, and down with planted tiles (`Economy.planted`), gifts and
  time. Under 25 they are calm, from 25 wary, from 60 angry.
- **Raids** are enemies with `"ink"` in `combat.enemies`. Robbers (`prowl`) take
  a ware from a flag no watch post sees and run home; under standing mushrooms
  nobody sees them (`is_seen`). Warriors storm posts, and a post that falls
  becomes theirs (`settle`). `combat.fizzers()` counts only the Baron's.
- **Land**: `land()` is closed to Bob (`Territory.problem`) until the post is
  taken or the pact is made. `planet_marks.gd` darkens it.
- **Ends**: goal `inkwood` is met by the Great Hall or by `make_pact()`. After a
  pact their posts shoot at Fizzers and the Baron's last waves come sooner. The
  outcome is kept in `progress.answers["pact"]` for the finale.
- On screen: `world/inkcaps.gd` (figures and houses), `world/raiders.gd` (raiders
  on the move), `scenes/ink_panel.gd` (talk or fight), `scenes/ink_mood.gd`.

`tests/chapter_player.gd` plays both ways (`peaceful`).

## The open world and the leaderboard

`sim/endless.gd`, `game/open_world.json`, level number `Level.OPEN` (0), with its
own button in the menu (`scenes/open_world_tile.gd`) once level 1 is won. No goal:
15 minutes of peace, then a wave every 3 minutes, in time on the clock at 1x
(`Economy.PACE` turns it into village time). `Endless.wave(n)` says what wave `n`
brings: two Fizzers more each time, more armour from wave 3, and from wave 7 on
each one stands and hits 12 % harder (`might`), so every run ends. A sensible test
player with barracks falls about wave 12, one who never drills a warrior in wave
4; who builds nothing in wave 4 as well. The Fizzers scout here too, but the first
`Endless.CARELESS` waves take the best guarded of the sides instead of the weakest.
All rewards and ideas of the levels count. A run is kept like a long level.

The last wave that landed is the score: `Progress.best_wave` on the device, and
`game/arcade_board.gd` with `page/board.js` sends it to the homeserver
(`POST /api/scores`, game `conquest`) when the ship falls, and shows the best
five (`GET /api/leaderboard/conquest`). The login cookie tells the server who plays;
a guest is asked to log in, and the best wave is sent the next time the
leaderboard opens (`Progress.sent_wave`).

## Fog, patrols and the map

`sim/sight.gd` (`Economy.sight`, wherever there is a border) holds the tiles
somebody has seen: the land inside the border and one tile beyond, two tiles
round squads and warriors lying in wait, three round patrols. Known once is known
for good. `Sight.clear(eco, tile)` is the question to ask, also where there is no fog.
A camp nobody has found can't be attacked (`Army.send_problem`: "not found"), does
not answer a tap, and its raids only show the post they are after.

`sim/patrols.gd`: one warrior, two patrols at most. He walks to where he is sent,
goes on to two more unknown places close by and comes home. A newly found camp
makes him turn back at once; known camps he walks around, or sneaks past where
there is no other way. Fizzers on the way are fought (`sim/skirmish.gd`). The next
step (`game/objective.gd`, kind "scout") asks for a patrol as long as the goal is
hidden. Neither rule knows chance, both are part of `game/snapshot.gd`.

`world/fog.gd` is one mesh over the whole planet, built once and drawn twice. How
thick the fog is stands in a small picture of the unfolded sphere
(`fog.gdshaderinc`) that holds the state before and after the last change, so
nothing is rebuilt when it rolls away. Over known land `mist.gdshader` lays a thin
veil. Over unknown land `fog.gdshader` lifts the mesh as a hull and sends each ray
through the layer in twelve steps (fewer on a slow device, `Stage.CLOUD`), through a block of cloud
(`world/grain/clouds.png`, made by `tools/textures/clouds.py`). Tom (2027-01-02):
high summits may stand out of the clouds, so `peak.gdshader` draws the mountains
once more on top, only what is higher than the clouds (`solid.gdshaderinc` is their
common look). What it hides is not drawn at all
(`PlanetView.knows`, `Flora.hide_unknown`), only ruins, sleepers and landing rings
glimmer through.

`scenes/planet_map.gd` in `scenes/map_box.gd` is the map: the planet as a flat disc
of equal areas around the ship. A tap turns the planet there; on fog it offers a
patrol (`UnitPanel`, kind "fog"). `scenes/fog_news.gd` tells what was found.

A test that is about fighting calls `lv.eco.sight.lift_all()` first.

## The animals of the woods

The simulation knows one animal per tile of wood (`sim/land.gd`) and nothing of its
ways. `world/herd.gd` makes them up in the view, for looks only: an animal walks
round the stalks (`SHAPES`), grazes, nibbles at a mushroom of its tile or drinks at
a shore at most two tiles away that is neither frozen, poisoned nor built on. One a
hunter is after sets out for nowhere new. `wildlife.gd` draws them; the height of the
mouth (`mouth`) says how low each kind bends, spreads its legs or sinks.

What an animal touches leans aside: `Herd` calls `Flora.nudge()` in every picture
while it does, and `Flora` swings the plant like a spring (`SWING`, `CALM`) until it
stands as before. Further away than `Herd.NEAR_EYE` nothing sways. Whoever adds a plant
that is not to be walked through lists it in `Herd.SHAPES`. Pictures:
`tools/herd_sheet.gd`.

## The shadow in the river

`world/river_beast.gd` lets something big swim by in the rivers: after 100 to 200
seconds of play and then every 5 to 9 minutes, for 6 to 13 seconds, and only on an
open stretch of river that is in the picture, known, not frozen and has no
bridge; near the border first, where the mist is thin. If there is none, it waits until the player looks at one. It is for looks only and
not part of the simulation or of a saved game. The water itself draws it
(`water.gdshader`, `beast*`): points along its back go to the shader each frame,
and while it is away one comparison is all it costs. Level 1 has lakes but no river.

## The shadows in the clouds

`world/cloud_flyers.gd` is the same for the sky: one to three winged shadows pass
through the closed clouds over unknown land, first after 60 to 140 seconds of play,
then every 4 to 7 minutes, for 5 to 9 seconds. They need a stretch of cloud in the
picture where nobody knows the land nor what lies next to it. `fog.gdshader` draws them
(`flyer*`, `flyers_*`) where the ray meets the height they fly at, behind the heads of the
same clouds. For looks only, and one comparison while they are away.

## Looks of border, tar and time

`world/fog.gd` with `fog.gdshader` is the fog beyond the border, see "Fog,
patrols and the map". `world/veil.gd` lays a layer over tiles that fades into
the rest: tar (`tar.gdshader`) round Fizzer camps and
the landing site. Tar leaves lakes and rivers out. `world/timers.gd` hangs a dial with the seconds left above
every house that is being built or is making something.

`world/taint.gd` makes all that lives on poisoned ground look ill: mushrooms and
plants turn grey, hang their heads and get glowing boils, water turns into a dark
brew with oil and scum, and no butterflies or fish are about. Like the snow
(`world/snow.gd`) it is a small picture of the whole planet (`world/tile_picture.gd`)
that the shaders look up, so nothing is built anew when the poison spreads or is
cleaned. It is for looks only and not part of the simulation or of a saved game.

## Pilzkette

Pilzfäller → Trockengestelle (`dryer`) → Sägewerk: frische Pilze (`Ware.LOG`) werden zu trockenen
Stielen (`Ware.DRIED`), erst diese lassen sich sägen. Fehlt Essen im Lager, werden frische Pilze
gegessen (`sim/needs.gd`). Gang in den Wald, Axthiebe und Gestelle sind reine Darstellung
(`world/timber.gd`), die Simulation zählt nur die Waren.

Gefällter Wald kommt von selbst erst nach `Land.REGROW` (20 Minuten Dorfzeit) wieder. Der Pilzgärtner
(`grower`, `sim/grove.gd`) setzt ein Feld nach dem anderen nach, es steht nach `Grove.RIPE`. Sein Beet hat
eine Mitte (höchstens `Grove.RANGE` Felder vom Haus) und zwei Größen. Solange der Spieler keins festlegt,
sucht er es selbst dort, wo Pilzfäller hinkommen, und nimmt Wiese nur, wenn ein Pilzfäller nichts mehr
hat: Wiese ist Baugrund. Er arbeitet auch in der Kälte, sonst ginge dem Mond der Brennstoff für immer aus.
Die Bedienung steht in `scenes/bed_box.gd`, Gang und Pflanzen in `world/nursery.gd`, das Wachsen zeigt
`world/flora.gd`.
