# Bob The Conqueror

Settle tiny planets, build roads and production chains with carriers and
builders you can watch at work, defend your settlement and conquer the next
planet. A real-time building and conquest game in the spirit of Die Siedler,
for the homeserver arcade (`/game/conquest`) and, later perhaps, iOS.

Bob from the [physics game](https://github.com/tombo92/PhysicsGame) is the
story's starting point: stranded in space, he lands on a planet of small
mushroom people, the Glimmer, who know no technology but learn fast.

## Status

**A world with surfaces, in English** (v0.11): three levels with an opening
film, music, a guide and decisions that shape the village. The game speaks
English; a button in the menu switches to German.

- A start menu over the turning planet; levels unlock one after the other.
  Stars and the best time are kept in a local save (`user://progress.json`).
- **Level 1, Crash Landing:** Bob's ship lies in its crater, and the Glimmer of
  the planet have never seen a machine. No attacks and no military: it is about
  surviving and rebuilding the ship. A pump at the lake and a garden bring water
  and food, a woodcutter, a sawmill and a quarry the material for three steps:
  mend the hull, set it upright, start the engine. Bob builds the first house of
  every kind himself, the Glimmer watch, and from then on they can do it and get
  faster each time. Tap a meadow, pick a building and see it as a ghost before
  you build; the flag and the road are placed for you.
- **Glimmer are a resource:** every building needs a free one who learns its job.
  New ones come when there is enough water and food. If something is missing,
  everybody works at half speed until it is there, but no level is lost by it.
- **Woods run out:** felled mushrooms take very long to grow back. A mushroom
  gardener plants new ones in a bed you lay out with two taps, and the animals
  return with the woods.
- **Level 2, Grey Sparks:** three chapters in about 40 minutes: 15 waves of
  Fizzers, later ones in armour, and three camps to drive them out of. A
  mine and a smelter make metal, and with metal a watch post gets a steel coat
  (holds twice as much, shoots slower) or a twin barrel (twice as fast, breaks
  sooner); only such posts pierce armour. Red dots show the way
  they will take, the build menu says how much of it a watch post covers. Call
  a wave early for bonus material, repair what was hit, tear down what stands
  in the wrong place. The level is lost if the capsule falls.
- **Level 3, Tower by Tower:** the Fizzers' planet hangs above the village. Tap
  it to fly over, tap a tower and your cannons break its shield, then land
  Glimmer by ship and take it. Captured towers fire along; the keep is the
  last, and its hard shield breaks only for cannons with power. So the village
  digs uranium, makes fuel rods and runs a reactor. The player sends its power to
  the workshops, the cannons or a force field. A reactor that falls bursts. The village goes on working and can be attacked meanwhile. The reward
  is lasting: watch posts reach four tiles in every level.
- **Level 4, The Frozen Moon:** houses only stand where it is warm. Mushroom
  stoves and heat wells thaw the ground, Glimmers sit in the ice, and a
  thawed river stops the Fizzers. Then three cold towers and the cold machine
  have to be taken, with a captain who storms or holds. The reward: two more
  free Glimmers in every level.
- **Level 5, The Ink Forest:** the Inkcaps live here too, and the mushroom
  woods are holy to them. Felling angers them, planting calms them. Wary ones
  rob roads, angry ones storm watch posts and keep them. The player ends it
  either way: by taking their Great Hall, or with gifts, new woods and a pact.
  The reward: watch posts hit a fifth harder in every level.
- Level 6, The Mycelium, is announced in the menu as coming soon.
- **Decisions:** once per level the Glimmer hold a council and you follow one of
  three ideas: craft, guard or star. Each has an advantage and a price, works in
  all later levels and changes how the village builds. A Fizzer who gives up, a trader and a Crystallite ask for more.
- **Three stars** per level: goal reached, played well, under the par time.
- Text scales up on phones (`UiKit.scale_for`), and turning the planet
  works like grabbing a globe, so it never spins away.
- Earlier (M0): a planet of 492 tiles you turn with a finger or the mouse;
  flags, roads, carriers, builders, the first production chain;
  a deterministic, headless-tested simulation (`godot/sim/`).

Design and plan: the concept document (Claude Docs, shared in the project).
Architecture: [docs/architecture.md](docs/architecture.md). Look and
interface: [docs/art-style.md](docs/art-style.md). Platform
decisions (web now, iOS possible): [docs/decisions/](docs/decisions).

## Playing and testing

```sh
godot --path godot                                    # play (Godot 4.8)
godot --headless --path godot --import                # once after adding classes
godot --headless --path godot -s tests/run_tests.gd   # tests, also run in CI
cd godot && gdlint $(git ls-files '*.gd')             # lint (pip install gdtoolkit)
```

Screenshot of a level after a scripted opening (`menu` instead of the
last argument shows the start menu; see the tool for the others):
`xvfb-run godot --path godot --resolution 1280x720 -s tools/shot_level.gd -- out.png 2 245`

## Web build

`web/` holds the Godot web export that the homeserver serves. It is
generated: pull requests never change it (CI refuses that; restore with
`git checkout origin/master -- web`). After a merge, CI exports the game,
checks it in a real browser, commits `web/` to `master` and starts the
homeserver's bump workflow, which opens the pull request that pins it.

To try a change locally, export with `godot/tools/export_web.sh` (needs
`pip install brotli`) and check it under the homeserver's CSP
(`tests/web/homeserver_csp.txt`):

```sh
pip install -r tests/web/requirements.txt
python3 tests/web/check_csp.py        # static: no eval() or foreign hosts
python3 tests/web/smoke.py            # local copy, phone landscape + desktop
python3 tests/web/smoke.py --browser webkit   # the engine of Safari on iPhone
godot --headless --path godot -s tools/perf_report.gd   # time per simulation tick
python3 tests/web/serve.py            # just serve it: http://127.0.0.1:8077/game/conquest
```

The page needs `'wasm-unsafe-eval'` (and `'unsafe-inline'` for Godot's
start script) in its CSP; the homeserver grants that to `/game/conquest`.

## CI, versions and releases

`.github/workflows/godot.yml`, on GitHub-hosted runners (the repository is
public, so minutes are free; the homeserver's CI Pi is not used):

| Job | Pull request | After a merge to `master` |
|-----|--------------|---------------------------|
| lint (gdlint, CSP check, release rules) | yes | yes |
| test (headless Godot suites) | yes | yes |
| web-guard (`web/` unchanged) | yes | – |
| web-build + browser-smoke | yes | yes |
| publish-web (commit `web/`, tag, release, start the homeserver bump) | – | yes |

`VERSION` is the single source of truth (the router serves it, the arcade
shows it). Every merge that changes the game becomes a patch release
(`v0.1.0` → `v0.1.1`), written back by the bot. For a new milestone the pull
request raises `VERSION` itself (e.g. `0.2.0`); `1.0.0` once the game is
released to visitors. Merges that touch only docs, tests or CI make no
release. Rules and their tests: action
`release-version` in [dev-kit](https://github.com/tombo92/dev-kit).

Pull requests labelled `automerge` that change only documentation are
merged by `automerge.yml` once every check is green (Homeserver ADR-039).

## In the homeserver

This repository is a git submodule of the
[homeserver](https://github.com/tombo92/Homeserver) at `modules/conquest/`.
The gateway autodiscovers `router.py`:

```
modules/conquest/
  router.py     FastAPI router: /game/conquest, /game/conquest/play/<file>,
                /game/conquest/api/health
  web/          Godot web export
  VERSION
```

While the game is switched off in the homeserver's maintenance list, only
admins can open it.
