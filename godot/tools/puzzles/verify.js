const L = require("./rules.js");
const N = +process.argv[2] || 100;
let bad = 0;
const check = (name, gen, good) => {
  const r = L.seeded(11); let fail = 0, worst = 0;
  for (let i = 0; i < N; i++) { const t = Date.now(); try { const p = L.retry(gen, r); worst = Math.max(worst, Date.now() - t); if (!good(p)) fail++; } catch (e) { fail++; } }
  bad += fail; console.log(name, `${N - fail}/${N} geprüft`, `langsamste ${worst} ms`);
};
check("Rohre (genau eine Lösung)", L.genPipes, p => L.pipeSolutions(p.start).length === 1 && L.pipesWon(p.solution));
check("Zahnräder (genau eine Lösung)", L.genGears, p => L.gearSolutions(p).length === 1 && L.gearWon(p, p.solution));
check("Mondkanone (jeder Kristall treffbar)", L.genCannon, p => p.solution.every(([d, v], i) => L.fly(p, ...L.aim(d, v)).hit.has(i)));
check("Lichtweg (genau eine Lösung)", L.genLight, p => L.lightSolutions(p).length === 1 && L.lightWon(p, p.solution) && !L.lightWon(p, {}));
check("Fällplan (mit 3 Schlägen lösbar, nicht mit 2)", L.genTrees, p => !L.fellPlan(p.cells, 2) && !!L.fellPlan(p.cells, 3));
check("Wippe (genau eine Lösung)", L.genSeesaw, p => L.seesawSolutions(p).length === 1);
check("Blumenzucht (Ziel züchtbar)", L.genGarden, p => L.breedDepth(p.start, p.target, 4) === p.depth);
check("Echolot (kluges Vorgehen schafft es)", L.genSonar, p => L.sonarRun(p.ores, p.actions).ok);
check("Moleküle (genau eine Lösung)", L.genMolecule, p => L.moleculeSolutions(p).length === 1 && L.moleculeWon(p, p.solution));
check("Zentrifuge (genau eine Lösung)", L.genRotor, p => L.rotorSolutions(p).length === 1 && L.rotorWon(p, p.solution));
check("Lampen (genau eine Lösung)", L.genCircuit, p => L.circuitSolutions(p).length === 1 && L.circuitWon(p, p.solution));
check("Baudrohne (Programm passt in die Plätze)", L.genDrone, p => L.flight(p, p.solution).won && L.shortest(p, [0, 1, 2, 3, 4]).length === p.slots);
check("Reaktor (genau eine Lösung)", L.genReactor, p => L.reactorSolutions(p).length === 1 && L.reactorWon(p, p.solution));
check("Rohre 2 (gekoppelt, lösbar)", L.genPipesLinked, p => L.pipesWon(p.solution) && p.links.every(([a, b]) => [1, 2, 3].some(k => [a, b].every(i => { let m = p.solution[i]; for (let t = 0; t < k; t++) m = L.turn(m); return m === p.start[i]; }))));
check("Rohre 3 (Drehungen reichen)", L.genPipesCounted, p => L.pipeSolutions(p.start).length === 1 && L.pipeTurns(p.start, p.solution) <= p.turns);
check("Fällplan 2 (alter Pilz bleibt)", L.genTreesOld, p => !!L.fellRuled(p.cells, 3, p.keep, false) && !L.fellRuled(p.cells, 2, p.keep, false));
check("Fällplan 3 (jede Richtung einmal)", L.genTreesWind, p => !!L.fellRuled(p.cells, 3, -1, true));
check("Wippe 2 (mit Abstand, eine Lösung)", L.genSeesaw2, p => L.seesawSolutions(p).filter(put => L.apart(p.fixed, put)).length === 1);
check("Wippe 3 (vier Steine, eine Lösung)", L.genSeesaw3, p => L.seesawSolutions(p).filter(put => L.apart(p.fixed, put)).length === 1);
process.exit(bad ? 1 : 0);
