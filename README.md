# Bob The Conquerer

Settle tiny planets, build roads and production chains with carriers and
builders you can watch at work, defend your settlement and conquer the next
planet. A real-time building and conquest game in the spirit of Die Siedler,
for the homeserver arcade (`/game/conquest`) and, later perhaps, iOS.

Bob from the [physics game](https://github.com/tombo92/PhysicsGame) is the
story's starting point: stranded in space, he lands on a planet of small
glowing aliens, the Glimmer, who are busy and completely without a plan.

## Status

**Milestone M0** (this repository's first version): the simulation runs and
can be watched.

- A planet of 492 tiles you turn with a finger or the mouse.
- Flags, roads and one carrier per road, builders walking to construction
  sites, and the first chain: mushroom cutter → sawmill → mushroom planks,
  plus a stone quarry and a watch post being built.
- Deterministic, headless-tested simulation (`godot/sim/`).

Design and plan: the concept document (Claude Docs, shared in the project).
Architecture: [docs/architecture.md](docs/architecture.md). Platform
decisions (web now, iOS possible): [docs/decisions/](docs/decisions).

## Playing and testing

```sh
godot --path godot                                    # play (Godot 4.8)
godot --headless --path godot --import                # once after adding classes
godot --headless --path godot -s tests/run_tests.gd   # tests, also run in CI
cd godot && gdlint $(git ls-files '*.gd')             # lint (pip install gdtoolkit)
```

Screenshot of the prototype:
`xvfb-run godot --path godot --resolution 1280x720 -s tools/screenshot.gd -- out.png 40`

## Web build

`web/` holds the Godot web export that the homeserver serves. Rebuild it with
`godot/tools/export_web.sh` (needs `pip install brotli`) whenever the game
changes and commit it with the change. Check it in a real browser under the
homeserver's CSP (`tests/web/homeserver_csp.txt`):

```sh
pip install fastapi uvicorn playwright
python3 tests/web/smoke.py            # local copy, phone landscape + desktop
python3 tests/web/serve.py            # just serve it: http://127.0.0.1:8077/game/conquest
```

The page needs `'wasm-unsafe-eval'` (and `'unsafe-inline'` for Godot's
start script) in its CSP; the homeserver grants that to `/game/conquest`.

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
