// Writes puzzles/bank.json: puzzles made and checked ahead of time, so that the
// phone never has to search for one (node tools/puzzles/make_bank.js).
const L = require("./rules.js");
const fs = require("fs");
const path = require("path");

const COUNT = 30;
let seed = 20261228;
const rng = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const num = v => Math.round(v * 10000) / 10000;
const entries = o => Object.entries(o).map(([k, v]) => [+k, v]);
const gear = g => [num(g.x), num(g.y), g.r];

const felled = p => ({ cells: entries(p.cells).map(([i, v]) => [i, v === "H" ? -1 : v === "R" ? -2 : v]), blows: p.blows, keep: p.keep ?? -1, wind: !!p.wind, solution: p.solution });
const beam = p => ({ fixed: entries(p.fixed), tray: p.tray, solution: entries(p.solution), apart: true });
const cogs = p => ({ motor: gear(p.motor), saw: gear(p.saw), need: p.need, pegs: p.pegs.map(q => [num(q.x), num(q.y)]), tray: p.tray, solution: p.solution, want: p.want, unlike: true });
const bed = p => ({ start: p.start.map(f => [f.c, f.t]), target: p.target, crosses: p.crosses, apart: true });
const KINDS = {
  pipes: [L.genPipes, p => p],
  gears: [L.genGears, p => ({ motor: gear(p.motor), saw: gear(p.saw), need: p.need, pegs: p.pegs.map(q => [num(q.x), num(q.y)]), tray: p.tray, solution: p.solution, want: p.want })],
  trees: [L.genTrees, p => ({ cells: entries(p.cells).map(([i, v]) => [i, v === "H" ? -1 : v === "R" ? -2 : v]), blows: p.blows, solution: p.solution })],
  seesaw: [L.genSeesaw, p => ({ fixed: entries(p.fixed), tray: p.tray, solution: entries(p.solution) })],
  garden: [L.genGarden, p => ({ start: p.start.map(f => [f.c, f.t]), target: p.target, crosses: p.crosses })],
  cannon: [L.genCannon, p => ({ rocks: p.rocks.map(k => [k.x, k.y, k.w, k.h]), targets: p.targets.map(t => [t.x, t.y]), solution: p.solution })],
  light: [L.genLight, p => ({ need: p.need, entry: p.entry, fixed: entries(p.fixed).map(([i, f]) => [i, f.t, f.c || ""]), crystals: entries(p.crystals), solution: entries(p.solution) })],
  sonar: [L.genSonar, p => ({ ores: p.ores, actions: p.actions })],
  molecule: [L.genMolecule, p => ({ atoms: p.atoms, edges: p.edges, need: p.need, solution: p.solution, cross: p.cross })],
  rotor: [L.genRotor, p => ({ fixed: p.fixed, blocked: p.blocked, tray: p.tray, solution: p.solution })],
  circuit: [L.genCircuit, p => ({ lamps: p.lamps, switches: p.switches, count: p.count, want: p.want, solution: p.solution })],
  drone: [L.genDrone, p => ({ start: p.start, plank: p.plank, house: p.house, rocks: p.rocks, slots: p.slots, solution: p.solution })],
  reactor: [L.genReactor, p => ({ clues: p.clues, solution: p.solution })],
 // Stage 2 and 3 of the building puzzles. Keep them last: the order of generation fixes the tasks.
  pipes2: [L.genPipesLinked, p => p],
  pipes3: [L.genPipesCounted, p => p],
  trees2: [L.genTreesOld, felled],
  trees3: [L.genTreesWind, felled],
  seesaw2: [L.genSeesaw2, beam],
  seesaw3: [L.genSeesaw3, beam],
  gears2: [L.genGears2, cogs],
  gears3: [L.genGears3, cogs],
  garden2: [L.genGarden2, bed],
  garden3: [L.genGarden3, bed],
};

const bank = {};
for (const [name, [gen, pack]] of Object.entries(KINDS)) {
  bank[name] = [];
  while (bank[name].length < COUNT) {
    const p = gen(rng);
    if (p) bank[name].push(pack(p));
  }
  console.log(name);
}
fs.writeFileSync(path.join(__dirname, "../../puzzles/bank.json"), JSON.stringify(bank) + "\n");
