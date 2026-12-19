# Architecture

The game lives in [`godot/`](../godot), a Godot 4.8 project. Platform
decisions: [decisions/001](decisions/001-godot-for-web-and-ios.md).

```
godot/
  sim/      simulation: no nodes, no input, no rendering
            planet.gd   tiles on a subdivided icosahedron (10·f²+2 tiles,
                        12 pentagons, the rest hexagons), terrain from a seed
            economy.gd  flags, roads, carriers, builders, construction sites,
                        production, ware routing
  game/     levels (M0: demo_level.gd)
  scenes/   what you can see: planet_view.gd builds the 3D planet and the
            settlement from primitive meshes and follows the simulation
  tests/    headless test runner
  tools/    export_web.sh, screenshot.gd
```

## Simulation

`Economy` is stepped at a fixed 0.1 s tick and never reads the clock or
input, so a run is repeatable (`test_runs_are_deterministic`).

- **Flags and roads.** Flags keep one free tile between them. A road is a
  chain of neighbouring tiles from one flag to another; tiles in between
  belong to the road.
- **Carriers.** Each road has exactly one carrier. It walks to the end
  where the most wares wait for its road, picks one up, carries it to the
  other end and puts it down (as in Die Siedler, a full flag makes it wait).
- **Wares.** A ware knows the building it is for. At each flag it takes the
  first road of the shortest route (Dijkstra over the flag graph, road
  length in tiles).
- **Requests.** A building lists the wares it still wants. New products go
  to the nearest building that wants them, construction sites first, else
  to the capsule (the store). The capsule sends stock to whoever asks.
- **Construction.** A builder walks from the capsule along the roads to the
  site. Once he is there and every material has arrived, the building grows
  over its build time and then starts working.

## View

`planet_view.gd` draws one flat polygon per tile (the dual of the triangle
grid) in one mesh, scatters mushrooms and boulders with `MultiMesh`, and
keeps one small node per building, flag, carrier and builder. Drag turns
the planet, wheel and pinch zoom, the button changes the game speed.
