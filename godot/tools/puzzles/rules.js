"use strict";
// Reine Spielregeln: Aufgaben erzeugen und auf Lösbarkeit prüfen. Läuft auch in node.
function seeded(seed) {
  return () => {
    seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t ^= t + Math.imul(t ^ (t >>> 7), 61 | t);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const int = (r, n) => Math.floor(r() * n);
const shuffled = (r, a) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = int(r, i + 1); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const retry = (gen, r) => { for (let t = 0; t < 6000; t++) { const p = gen(r); if (p) return p; } throw new Error("keine Aufgabe gefunden"); };

// ---------------- Rohre
const DIRS = [[0, -1], [1, 0], [0, 1], [-1, 0]];
const turn = m => ((m << 1) | (m >> 3)) & 15;
const N = 4;
function wetOrder(s) { // nasse Felder mit Abstand zum Brunnen
  const d = new Map([[0, 0]]), q = [0];
  while (q.length) {
    const i = q.shift(), x = i % N, y = i / N | 0;
    DIRS.forEach(([dx, dy], k) => {
      const a = x + dx, b = y + dy, j = b * N + a;
      if (a >= 0 && b >= 0 && a < N && b < N && s[i] & 1 << k && s[j] & 1 << (k + 2) % 4 && !d.has(j)) { d.set(j, d.get(i) + 1); q.push(j); }
    });
  }
  return d;
}
function tight(s, i, m) {
  const x = i % N, y = i / N | 0;
  return !(y === 0 && m & 1) && !(x === N - 1 && m & 2) && !(y === N - 1 && m & 4) && !(x === 0 && m & 8)
    && (y === 0 || !!(m & 1) === !!(s[i - N] & 4)) && (x === 0 || !!(m & 8) === !!(s[i - 1] & 2));
}
const pipesWon = s => s.every((m, i) => tight(s, i, m)) && wetOrder(s).size === N * N;
function pipeSolutions(shapes) {
  const found = [], s = [];
  const options = shapes.map(m => [...new Set([m, turn(m), turn(turn(m)), turn(turn(turn(m)))])]);
  const walk = i => {
    if (found.length > 1) return;
    if (i === N * N) { if (wetOrder(s).size === N * N) found.push(s.slice()); return; }
    for (const m of options[i]) if (tight(s, i, m)) { s[i] = m; walk(i + 1); s.length = i; }
  };
  walk(0);
  return found;
}
function genPipes(r) {
  const open = Array(N * N).fill(0), seen = new Set([0]), edge = [0];
  while (seen.size < N * N) {
    const i = edge[int(r, edge.length)], x = i % N, y = i / N | 0;
    const next = DIRS.map(([dx, dy], d) => [x + dx, y + dy, d]).filter(([a, b]) => a >= 0 && b >= 0 && a < N && b < N && !seen.has(b * N + a));
    if (!next.length) { edge.splice(edge.indexOf(i), 1); continue; }
    const [a, b, d] = next[int(r, next.length)], j = b * N + a;
    open[i] |= 1 << d; open[j] |= 1 << (d + 2) % 4; seen.add(j); edge.push(j);
  }
  if (pipeSolutions(open).length !== 1) return null;
  const start = open.map(m => { for (let k = int(r, 4); k > 0; k--) m = turn(m); return m; });
  return pipesWon(start) ? null : { start, solution: open };
}

// ---------------- Zahnräder. Längen in Einheiten; zwei Räder greifen, wenn Abstand = Summe der Radien.
const GW = 17, GH = 10.6;
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
// gears: [{x,y,r}], Index 0 ist der Motor. Liefert Drehsinn je Rad, Klemmen und Überlappung.
function train(gears) {
  const spin = gears.map(() => 0); spin[0] = 1;
  let jam = false, overlap = false;
  const q = [0];
  for (let i = 0; i < gears.length; i++) for (let j = i + 1; j < gears.length; j++) if (dist(gears[i], gears[j]) < gears[i].r + gears[j].r - 0.08) overlap = true;
  while (q.length) {
    const i = q.pop();
    gears.forEach((g, j) => {
      if (j === i || Math.abs(dist(g, gears[i]) - g.r - gears[i].r) > 0.08) return;
      if (!spin[j]) { spin[j] = -spin[i]; q.push(j); } else if (spin[j] === spin[i]) jam = true;
    });
  }
  return { spin, jam, overlap };
}
// put: je Zapfen ein Radius oder 0.
function gearWon(p, put) {
  const list = [p.motor, p.saw, ...p.pegs.flatMap((q, i) => put[i] ? [{ x: q.x, y: q.y, r: put[i] }] : [])];
  if (list.length !== p.need + 2) return false;
  const t = train(list);
  return !t.jam && !t.overlap && t.spin[1] === p.want && t.spin.every(v => v);
}
function gearSolutions(p) {
  const found = [], put = p.pegs.map(() => 0);
  const walk = (from, tray) => {
    if (found.length > 1) return;
    if (p.tray.length - tray.length === p.need) { if (gearWon(p, put)) found.push(put.slice()); return; }
    for (let i = from; i < p.pegs.length; i++) for (const size of new Set(tray)) {
      const me = { x: p.pegs[i].x, y: p.pegs[i].y, r: size };
      const others = [p.motor, p.saw, ...p.pegs.flatMap((q, k) => put[k] ? [{ x: q.x, y: q.y, r: put[k] }] : [])];
      if (others.some(o => dist(o, me) < o.r + size - 0.08)) continue;
      put[i] = size;
      const rest = tray.slice(); rest.splice(rest.indexOf(size), 1);
      walk(i + 1, rest);
      put[i] = 0;
    }
  };
  walk(0, p.tray);
  return found;
}
function genGears(r) {
  const need = 4, motor = { x: 2.2, y: 2.4 + r() * 5.8, r: 1.5 }, chain = [motor];
  const inside = g => g.x - g.r > 0 && g.x + g.r < GW && g.y - g.r > 0 && g.y + g.r < GH;
  for (let k = 0; k <= need; k++) {
    const prev = chain[chain.length - 1], size = k === need ? 1.5 : [1, 1.5, 2][int(r, 3)];
    const a = [-75, -45, -20, 0, 20, 45, 75][int(r, 7)] * Math.PI / 180;
    const g = { x: prev.x + Math.cos(a) * (prev.r + size), y: prev.y + Math.sin(a) * (prev.r + size), r: size };
    if (!inside(g) || chain.slice(0, -1).some(o => dist(o, g) < o.r + g.r + 0.3)) return null;
    chain.push(g);
  }
  const saw = chain.pop(), used = chain.slice(1);
  if (saw.x < 10) return null;
  const pegs = used.map(g => ({ x: g.x, y: g.y }));
  for (let t = 0; t < 200 && pegs.length < 10; t++) {
    const q = { x: 2 + r() * 13, y: 1.5 + r() * 7.6 };
    if ([motor, saw].every(o => dist(o, q) > o.r + 1) && pegs.every(o => dist(o, q) > 1.7)) pegs.push(q);
  }
  const order = shuffled(r, pegs.map((_, i) => i));
  const extra = [1, 1.5, 2][int(r, 3)];
  const p = { motor, saw, need, pegs: order.map(i => pegs[i]), tray: [...used.map(g => g.r), extra].sort() };
  p.solution = order.map(i => i < used.length ? used[i].r : 0);
  p.want = train([motor, saw, ...used]).spin[1];
  return gearWon(p, p.solution) && gearSolutions(p).length === 1 ? p : null;
}

// ---------------- Mondkanone: Schleuderschuss mit geringer Schwerkraft
const MW = 680, MH = 420, GRAV = 140, STEP = 1 / 120, GUN = { x: 55, y: 360 };
// Fliegt, bis der Schuss die Welt verlässt, den Boden oder einen Fels trifft.
function fly(p, vx, vy) {
  const path = [], hit = new Set();
  let x = GUN.x, y = GUN.y;
  for (let t = 0; t < 1400; t++) {
    vy += GRAV * STEP; x += vx * STEP; y += vy * STEP; path.push([x, y]);
    p.targets.forEach((c, i) => { if (Math.hypot(x - c.x, y - c.y) < c.r + 6) hit.add(i); });
    if (x > MW || x < 0 || y > MH - 40 || p.rocks.some(k => x > k.x - 5 && x < k.x + k.w + 5 && y > k.y - 5 && y < k.y + k.h + 5)) break;
  }
  return { path, hit };
}
const aim = (deg, speed) => [Math.cos(deg * Math.PI / 180) * speed, -Math.sin(deg * Math.PI / 180) * speed];
function cannonSolution(p, i) {
  for (let deg = 20; deg <= 80; deg += 2) for (let v = 160; v <= 420; v += 5) if (fly(p, ...aim(deg, v)).hit.has(i)) return [deg, v];
  return null;
}
function genCannon(r) {
  const rocks = [{ x: 220 + int(r, 60), y: 380 - 90 - int(r, 90), w: 34 }, { x: 430 + int(r, 60), y: 40 + int(r, 90), w: 80, h: 30 }];
  rocks[0].h = MH - 40 - rocks[0].y;
  const p = { rocks, targets: [] };
  for (let t = 0; t < 40 && p.targets.length < 3; t++) {
    const { path } = fly(p, ...aim(28 + int(r, 50), 220 + int(r, 190)));
    const spots = path.filter(([x, y]) => x > 180 && x < MW - 30 && y > 60 && y < MH - 60);
    if (!spots.length) continue;
    const [x, y] = spots[int(r, spots.length)];
    if (p.targets.every(c => Math.hypot(c.x - x, c.y - y) > 130) && rocks.every(k => x < k.x - 25 || x > k.x + k.w + 25 || y < k.y - 25 || y > k.y + k.h + 25)) p.targets.push({ x, y, r: 16 });
  }
  if (p.targets.length < 3) return null;
  p.solution = p.targets.map((_, i) => cannonSolution(p, i));
  return p.solution.every(v => v) ? p : null;
}

// ---------------- Lichtweg: Spiegel setzen, Filter färbt, Strahlteiler verdoppelt
const LW = 8, LH = 6;
// cells: Map Feld -> {t:"mirror"|"split"|"filter"|"wall", d?, c?}
function trace(p, mirrors) {
  const beams = [{ x: -1, y: p.entry, dx: 1, dy: 0, c: "w" }], segs = [], lit = new Map(), seen = new Set();
  while (beams.length) {
    let { x, y, dx, dy, c } = beams.pop();
    for (;;) {
      const nx = x + dx, ny = y + dy;
      segs.push([x, y, nx, ny, c]);
      if (nx < 0 || ny < 0 || nx >= LW || ny >= LH) break;
      x = nx; y = ny;
      const i = y * LW + x, key = `${i},${dx},${dy},${c}`;
      if (seen.has(key)) break;
      seen.add(key);
      const m = mirrors[i], f = p.fixed[i];
      if (p.crystals[i]) { if (!lit.has(i)) lit.set(i, new Set()); lit.get(i).add(c); }
      if (m) [dx, dy] = m === 1 ? [-dy, -dx] : [dy, dx];
      else if (f) {
        if (f.t === "wall") break;
        if (f.t === "filter") c = f.c;
        if (f.t === "split") beams.push({ x, y, dx: -dy, dy: -dx, c });
      }
    }
  }
  return { segs, lit };
}
const lightWon = (p, mirrors) => { const { lit } = trace(p, mirrors); return Object.entries(p.crystals).every(([i, c]) => lit.get(+i)?.has(c)); };
function lightSolutions(p) {
  const free = [];
  for (let i = 0; i < LW * LH; i++) if (!p.fixed[i] && !p.crystals[i]) free.push(i);
  const found = [], put = {};
  // Nur Felder, die ein Strahl erreicht, können etwas ändern.
  const seen = new Set();
  const walk = left => {
    if (found.length > 1) return;
    if (!left) { const key = Object.entries(put).join(";"); if (!seen.has(key) && lightWon(p, put)) { seen.add(key); found.push({ ...put }); } return; }
    const reached = new Set(trace(p, put).segs.map(s => s[3] * LW + s[2]));
    for (const i of free) if (!put[i] && reached.has(i)) for (const d of [1, 2]) { put[i] = d; walk(left - 1); delete put[i]; }
  };
  walk(p.need);
  return found;
}
function genLight(r) {
  const p = { need: 3, entry: 1 + int(r, LH - 2), fixed: {}, crystals: {} };
  const cells = shuffled(r, [...Array(LW * LH).keys()]).filter(i => i % LW > 0);
  p.fixed[cells.pop()] = { t: "split" };
  p.fixed[cells.pop()] = { t: "filter", c: "r" };
  p.fixed[cells.pop()] = { t: "filter", c: "b" };
  for (let k = 0; k < 5; k++) p.fixed[cells.pop()] = { t: "wall" };
  const put = {};
  for (let k = 0; k < p.need; k++) {
    const path = [...new Set(trace(p, put).segs.map(s => s[3] * LW + s[2]))].filter(i => i >= 0 && i < LW * LH && !p.fixed[i] && !put[i]);
    if (!path.length) return null;
    put[path[int(r, path.length)]] = 1 + int(r, 2);
  }
  const end = trace(p, put), hit = new Map();
  const dark = trace(p, {}).segs.map(v => v[3] * LW + v[2]); // ohne Spiegel schon beleuchtete Felder zählen nicht
  for (const [x, y, nx, ny, c] of end.segs) if (nx >= 0 && ny >= 0 && nx < LW && ny < LH) { const i = ny * LW + nx; if (!p.fixed[i] && !put[i] && !dark.includes(i)) hit.set(i, c); }
  // Kristalle in verschiedenen Farben, möglichst weit hinten.
  const want = {};
  for (const [i, c] of shuffled(r, [...hit])) (want[c] = want[c] || []).push(i);
  if (Object.keys(want).length < 2) return null;
  const picks = shuffled(r, Object.entries(want).flatMap(([c, list]) => list.slice(0, 2).map(i => [i, c]))).slice(0, 3);
  if (picks.length < 3 || new Set(picks.map(v => v[1])).size < 2) return null;
  for (const [i, c] of picks) p.crystals[i] = c;
  p.solution = put;
  if (!lightWon(p, put)) return null;
  // Jeder Spiegel muss nötig sein.
  if (Object.keys(put).some(i => { const less = { ...put }; delete less[i]; return lightWon(p, less); })) return null;
  return lightSolutions(p).length === 1 ? p : null;
}


// ---------------- Fällplan: ein gefällter Baum stößt die Bäume in Fallrichtung mit um
const TW = 6, TH = 5;
// cells: Feld -> Höhe 1..3, "H" Haus, "R" Fels
function fell(cells, i, d) {
  const out = { ...cells }, order = [];
  const go = (i, d, wait) => {
    const h = out[i]; delete out[i];
    let x = i % TW, y = i / TW | 0;
    const next = [];
    for (let k = 1; k <= h; k++) {
      x += DIRS[d][0]; y += DIRS[d][1];
      if (x < 0 || y < 0 || x >= TW || y >= TH) break;
      const j = y * TW + x;
      if (out[j] === "H") return false;
      if (out[j] === "R") break;
      if (out[j]) next.push(j);
    }
    order.push({ i, d, h, wait });
    return next.every(j => !out[j] || go(j, d, wait + 1));
  };
  return go(i, d, 0) ? { cells: out, order } : null;
}
const treesLeft = cells => Object.keys(cells).filter(k => typeof cells[k] === "number");
function fellPlan(cells, blows) {
  if (!treesLeft(cells).length) return [];
  if (!blows) return null;
  for (const i of treesLeft(cells)) for (let d = 0; d < 4; d++) {
    const r = fell(cells, +i, d);
    if (!r) continue;
    const rest = fellPlan(r.cells, blows - 1);
    if (rest) return [[+i, d], ...rest];
  }
  return null;
}
// Die Bäume werden entlang dreier Fallketten gepflanzt, dann wird nachgeprüft.
function genTrees(r) {
  const spots = shuffled(r, [...Array(TW * TH).keys()]), cells = {};
  for (const v of ["H", "H", "R", "R"]) cells[spots.pop()] = v;
  let count = 0;
  const grow = (i, d, depth) => {
    const h = 1 + int(r, 3);
    cells[i] = h; count++;
    let x = i % TW, y = i / TW | 0;
    for (let k = 0; k < h; k++) {
      x += DIRS[d][0]; y += DIRS[d][1];
      const j = y * TW + x;
      if (x < 0 || y < 0 || x >= TW || y >= TH || cells[j]) break;
      if (count < 12 && depth < 4 && r() < 0.7) grow(j, int(r, 4), depth + 1);
    }
  };
  for (const i of spots) if (count < 9 && !cells[i]) grow(i, int(r, 4), 0);
  if (count < 9 || count > 12 || fellPlan(cells, 2)) return null;
  const plan = fellPlan(cells, 3);
  return plan ? { cells, blows: 3, solution: plan } : null;
}

// ---------------- Wippe: Hebelgesetz, alle Steine auflegen und waagrecht
const NOTCH = [-5, -4, -3, -2, -1, 1, 2, 3, 4, 5];
function seesawSolutions(p) {
  const found = new Map();
  const walk = (k, put, sum) => {
    if (k === p.tray.length) { if (!sum) found.set(JSON.stringify(Object.entries(put).sort()), { ...put }); return; }
    for (const n of NOTCH) if (!(n in put) && !(n in p.fixed)) { put[n] = p.tray[k]; walk(k + 1, put, sum + n * p.tray[k]); delete put[n]; }
  };
  walk(0, {}, Object.entries(p.fixed).reduce((t, [n, m]) => t + n * m, 0));
  return [...found.values()];
}
function genSeesaw(r) {
  const n = shuffled(r, NOTCH), fixed = {};
  for (let k = 0; k < 3; k++) fixed[n[k]] = 2 + int(r, 7);
  const tray = shuffled(r, [1, 2, 3, 4, 5, 6, 7, 8, 9]).slice(0, 3);
  const found = seesawSolutions({ fixed, tray });
  return found.length === 1 ? { fixed, tray, solution: found[0] } : null;
}

// ---------------- Blumenzucht: Mendel mit zwei Merkmalen
// Gene: Farbe RR rot, Rr rosa, rr weiß. Wuchs T_ groß, tt klein.
const FLOWER_KEY = f => f.c * 10 + f.t; // c, t = Zahl der großen Gene 0..2
function cross(a, b) {
  const gam = f => f === 0 ? [0] : f === 2 ? [1] : [0, 1];
  const out = new Map();
  for (const x of gam(a.c)) for (const y of gam(b.c)) for (const u of gam(a.t)) for (const v of gam(b.t)) {
    const f = { c: x + y, t: u + v };
    out.set(FLOWER_KEY(f), f);
  }
  return [...out.values()];
}
const looks = f => `${f.c}${f.t > 0 ? 1 : 0}`;
function breedDepth(start, target, max) {
  let level = [start];
  for (let d = 1; d <= max; d++) {
    const next = [];
    for (const have of level) for (let i = 0; i < have.length; i++) for (let j = i; j < have.length; j++)
      for (const kid of cross(have[i], have[j])) {
        if (looks(kid) === target) return d;
        if (!have.some(f => FLOWER_KEY(f) === FLOWER_KEY(kid))) next.push([...have, kid]);
      }
    level = next;
  }
  return 0;
}
function genGarden(r) {
  const any = () => ({ c: int(r, 3), t: int(r, 3) });
  const start = [any(), any()], want = any(), target = looks(want);
  if (start.some(f => looks(f) === target)) return null;
  const depth = breedDepth(start, target, 3);
  return depth === 3 || (depth === 2 && r() < 0.15) ? { start, target, crosses: depth + 1, depth } : null;
}

// ---------------- Echolot: Klopfen zeigt den Abstand zur nächsten Ader
const SW = 8, SH = 5, ORES = 3;
const gap = (a, b) => Math.abs(a % SW - b % SW) + Math.abs((a / SW | 0) - (b / SW | 0));
const sonar = (ores, i) => Math.min(...ores.map(o => gap(o, i)));
let ALL_ORES = null;
function allOres() {
  if (ALL_ORES) return ALL_ORES;
  ALL_ORES = [];
  for (let a = 0; a < SW * SH; a++) for (let b = a + 1; b < SW * SH; b++) for (let c = b + 1; c < SW * SH; c++) ALL_ORES.push([a, b, c]);
  return ALL_ORES;
}
// Kluges Vorgehen: graben, wo die Ader sicher ist, sonst dort klopfen, wo die Antwort am meisten verrät.
function sonarRun(ores, limit) {
  let left = allOres(), found = [], used = 0;
  const probed = new Set();
  while (found.length < ORES && used < limit) {
    const chance = Array(SW * SH).fill(0);
    for (const c of left) for (const o of c) chance[o]++;
    let pick = -1;
    for (let i = 0; i < SW * SH; i++) if (chance[i] === left.length && !probed.has("d" + i)) pick = i;
    let dig = pick >= 0;
    if (!dig) {
      let best = Infinity;
      for (let i = 0; i < SW * SH; i++) {
        if (probed.has("p" + i)) continue;
        const groups = {};
        for (let k = 0; k < left.length; k += Math.max(1, left.length >> 9)) { const v = sonar(left[k], i); groups[v] = (groups[v] || 0) + 1; }
        const score = Object.values(groups).reduce((t, n) => t + n * n, 0);
        if (score < best) { best = score; pick = i; }
      }
    }
    used++;
    if (dig) { probed.add("d" + pick); found.push(pick); }
    else {
      probed.add("p" + pick);
      const v = sonar(ores, pick);
      left = left.filter(c => sonar(c, pick) === v);
    }
  }
  return { ok: found.length === ORES, used };
}
function genSonar(r) {
  const ores = shuffled(r, [...Array(SW * SH).keys()]).slice(0, ORES);
  const run = sonarRun(ores, 12);
  return run.ok ? { ores, actions: Math.min(14, run.used + 3), used: run.used } : null;
}

// ---------------- Moleküle: Atome nach Wertigkeit verbinden
const MS = 5;
function genMolecule(r) {
  const cells = new Set([int(r, MS * MS)]), used = new Set(cells), bonds = [];
  for (let t = 0; t < 300 && cells.size < 9; t++) {
    const from = [...cells][int(r, cells.size)], [dx, dy] = DIRS[int(r, 4)], len = 1 + int(r, 2), way = [];
    let x = from % MS, y = from / MS | 0, fine = true;
    for (let k = 0; k < len; k++) { x += dx; y += dy; if (x < 0 || y < 0 || x >= MS || y >= MS || used.has(y * MS + x)) { fine = false; break; } way.push(y * MS + x); }
    if (!fine) continue;
    const to = way[way.length - 1];
    way.forEach(c => used.add(c)); cells.add(to); bonds.push([from, to, 1 + (r() < 0.3 ? 1 : 0)]);
  }
  if (cells.size < 8) return null;
  const atoms = [...cells].sort((a, b) => a - b), edges = [];
  const between = (a, b) => { const step = (a / MS | 0) === (b / MS | 0) ? 1 : MS, out = []; for (let c = a + step; c < b; c += step) out.push(c); return out; };
  for (const a of atoms) for (const b of atoms) if (a < b && (a % MS === b % MS || (a / MS | 0) === (b / MS | 0)) && !between(a, b).some(c => cells.has(c))) edges.push([a, b, between(a, b)]);
  const truth = edges.map(([a, b]) => { const f = bonds.find(([p, q]) => Math.min(p, q) === a && Math.max(p, q) === b); return f ? f[2] : 0; });
  const need = atoms.map(a => edges.reduce((t, e, k) => t + (e[0] === a || e[1] === a ? truth[k] : 0), 0));
  if (need.some(v => v > 4)) return null;
  const p = { atoms, edges, need, solution: truth, cross: edges.map((e, i) => edges.map((f, j) => i !== j && e[2].some(c => f[2].includes(c)) ? j : -1).filter(j => j >= 0)) };
  return moleculeSolutions(p).length === 1 ? p : null;
}
const bondSum = (p, s, a) => p.edges.reduce((t, e, k) => t + (e[0] === a || e[1] === a ? s[k] || 0 : 0), 0);
function moleculeWon(p, s) {
  if (!p.atoms.every((a, k) => bondSum(p, s, a) === p.need[k]) || s.some((v, i) => v && p.cross[i].some(j => s[j]))) return false;
  const seen = new Set([p.atoms[0]]), q = [p.atoms[0]];
  while (q.length) { const a = q.pop(); p.edges.forEach(([m, n], k) => { const o = m === a ? n : n === a ? m : null; if (s[k] && o !== null && !seen.has(o)) { seen.add(o); q.push(o); } }); }
  return seen.size === p.atoms.length;
}
function moleculeSolutions(p) {
  const found = [], s = [];
  const last = p.atoms.map(a => p.edges.reduce((m, e, k) => e[0] === a || e[1] === a ? k : m, -1));
  const walk = i => {
    if (found.length > 1) return;
    if (i === p.edges.length) { if (moleculeWon(p, s)) found.push(s.slice()); return; }
    for (let v = 0; v <= 3; v++) {
      if (v && p.cross[i].some(j => s[j])) continue;
      s[i] = v;
      if (p.atoms.every((a, k) => { const t = bondSum(p, s, a); return t <= p.need[k] && (last[k] !== i || t === p.need[k]); })) walk(i + 1);
      s.length = i;
    }
  };
  walk(0);
  return found;
}

// ---------------- Zentrifuge: Röhrchen so einsetzen, dass der Schwerpunkt in der Mitte liegt
const pull = s => s.reduce((p, m, i) => [p[0] + m * Math.cos(i * Math.PI / 6), p[1] + m * Math.sin(i * Math.PI / 6)], [0, 0]);
const rotorWon = (p, s) => p.tray.length === s.filter((v, i) => v && !p.fixed[i]).length && Math.hypot(...pull(s.map((v, i) => p.fixed[i] || v))) < 1e-6;
function rotorSolutions(p) {
  const found = new Map(), open = [...Array(12).keys()].filter(i => !p.fixed[i] && !p.blocked.includes(i)), s = Array(12).fill(0);
  const walk = k => {
    if (k === p.tray.length) { if (rotorWon(p, s)) found.set(s.join(), s.slice()); return; }
    for (const i of open) if (!s[i]) { s[i] = p.tray[k]; walk(k + 1); s[i] = 0; }
  };
  walk(0);
  return [...found.values()];
}
function genRotor(r) {
  const truth = Array(12).fill(0);
  const put = (step, m) => { const o = shuffled(r, [...Array(step).keys()]).find(o => { for (let i = o; i < 12; i += step) if (truth[i]) return false; return true; }); if (o === undefined) return false; for (let i = o; i < 12; i += step) truth[i] = m; return true; };
  const m = shuffled(r, [2, 3, 4, 5]);
  if (!put(4, m[0]) || !put(6, m[1]) || !put(6, m[2])) return null;
  const filled = [...Array(12).keys()].filter(i => truth[i]);
  const two = shuffled(r, filled).slice(0, 2), fixed = Array(12).fill(0);
  two.forEach(i => fixed[i] = truth[i]);
  const blocked = shuffled(r, [...Array(12).keys()].filter(i => !truth[i])).slice(0, 2);
  const tray = filled.filter(i => !two.includes(i)).map(i => truth[i]).sort();
  const p = { fixed, blocked, tray };
  const found = rotorSolutions(p);
  return found.length === 1 ? { ...p, solution: found[0] } : null;
}

// ---------------- Lampen: Schalter schließen, bis jede Lampe richtig hell ist
const CW = 4, CH = 3, WIRES = [];
for (let i = 0; i < CW * CH; i++) { if (i % CW < CW - 1) WIRES.push([i, i + 1]); if (i + CW < CW * CH) WIRES.push([i, i + CW]); }
// Knotenspannungen nach Kirchhoff. Lampe = 1 Ohm, geschlossener Schalter fast 0.
function power(p, closed) {
  const n = CW * CH, G = WIRES.map((_, k) => p.lamps.includes(k) ? 1 : closed[p.switches.indexOf(k)] ? 1e5 : 0);
  const M = [...Array(n)].map(() => Array(n + 1).fill(0));
  WIRES.forEach(([a, b], k) => { M[a][a] += G[k]; M[b][b] += G[k]; M[a][b] -= G[k]; M[b][a] -= G[k]; });
  for (let i = 0; i < n; i++) M[i][i] += 1e-9;
  for (const [i, u] of [[0, 1], [n - 1, 0]]) { M[i].fill(0); M[i][i] = 1; M[i][n] = u; }
  for (let c = 0; c < n; c++) {
    let q = c; for (let i = c + 1; i < n; i++) if (Math.abs(M[i][c]) > Math.abs(M[q][c])) q = i;
    [M[c], M[q]] = [M[q], M[c]];
    for (let i = 0; i < n; i++) if (i !== c && M[i][c]) { const f = M[i][c] / M[c][c]; for (let k = c; k <= n; k++) M[i][k] -= f * M[c][k]; }
  }
  const U = [...Array(n)].map((_, i) => M[i][n] / M[i][i]);
  const total = WIRES.reduce((t, [a, b], k) => t + (a === 0 || b === 0 ? G[k] * Math.abs(U[a] - U[b]) : 0), 0);
  const light = p.lamps.map(k => { const u = Math.abs(U[WIRES[k][0]] - U[WIRES[k][1]]); return u < 0.05 ? 0 : u < 0.4 ? 1 : u < 0.75 ? 2 : 3; });
  return { short: total > 50, light };
}
function circuitWon(p, s) {
  if (s.reduce((a, b) => a + b, 0) !== p.count) return false;
  const now = power(p, s);
  return !now.short && now.light.join() === p.want.join();
}
function circuitSolutions(p) {
  const found = [], s = Array(p.switches.length).fill(0);
  const walk = (from, left) => {
    if (found.length > 1) return;
    if (!left) { if (circuitWon(p, s)) found.push(s.slice()); return; }
    for (let i = from; i <= p.switches.length - left; i++) { s[i] = 1; walk(i + 1, left - 1); s[i] = 0; }
  };
  walk(0, p.count);
  return found;
}
function genCircuit(r) {
  const lamps = shuffled(r, [...WIRES.keys()]).slice(0, 4);
  const p = { lamps, switches: [...WIRES.keys()].filter(i => !lamps.includes(i)) };
  const truth = p.switches.map(() => r() < 0.45 ? 1 : 0), want = power(p, truth);
  if (truth.filter(v => v).length < 4 || want.short || want.light.filter(v => v).length < 3 || new Set(want.light).size < 2) return null;
  p.count = truth.reduce((a, b) => a + b, 0); p.want = want.light; p.solution = truth;
  return circuitSolutions(p).length === 1 ? p : null;
}

// ---------------- Baudrohne: Befehle legen, Start drücken. "×2" verdoppelt den nächsten Pfeil.
const DW = 7, DH = 5;
function flight(p, program) {
  let pos = p.start, carry = false, twice = 1;
  const path = [{ pos, carry }];
  for (const c of program) {
    if (c === 4) { twice *= 2; continue; }
    for (let k = 0; k < twice; k++) {
      const x = pos % DW + DIRS[c][0], y = (pos / DW | 0) + DIRS[c][1], next = y * DW + x;
      if (x < 0 || y < 0 || x >= DW || y >= DH || p.rocks.includes(next)) return { path, crash: true, won: false };
      pos = next;
      if (pos === p.plank) carry = true;
      path.push({ pos, carry });
      if (carry && pos === p.house) return { path, crash: false, won: true };
    }
    twice = 1;
  }
  return { path, crash: false, won: false };
}
// Kürzestes Programm per Breitensuche über (Feld, trägt, Verdoppler).
function shortest(p, commands) {
  const q = [[p.start, false, 1, []]], seen = new Set([`${p.start},false,1`]);
  while (q.length) {
    const [pos, carry, twice, prog] = q.shift();
    for (const c of commands) {
      let at = pos, has = carry, t = twice, ok = true, won = false;
      if (c === 4) { t = twice * 2; ok = t <= 4; }
      else {
        for (let k = 0; k < twice && ok && !won; k++) {
          const x = at % DW + DIRS[c][0], y = (at / DW | 0) + DIRS[c][1];
          if (x < 0 || y < 0 || x >= DW || y >= DH || p.rocks.includes(y * DW + x)) ok = false;
          else { at = y * DW + x; if (at === p.plank) has = true; won = has && at === p.house; }
        }
        t = 1;
      }
      if (!ok) continue;
      if (won) return [...prog, c];
      const key = `${at},${has},${t}`;
      if (!seen.has(key)) { seen.add(key); q.push([at, has, t, [...prog, c]]); }
    }
  }
  return null;
}
function genDrone(r) {
  const cells = shuffled(r, [...Array(DW * DH).keys()]);
  const p = { start: cells.pop(), plank: cells.pop(), house: cells.pop(), rocks: cells.slice(0, 8) };
  const best = shortest(p, [0, 1, 2, 3, 4]), plain = shortest(p, [0, 1, 2, 3]);
  if (!best || !plain || best.length < 7 || best.length > 12 || plain.length - best.length < 2) return null;
  p.slots = best.length; p.solution = best;
  return p;
}

// ---------------- Reaktor: Steuerstäbe setzen, jede Sonde zählt die erreichten Felder
const RN = 6, RAYS = [...Array(RN * RN)].map((_, i) => DIRS.map(([dx, dy]) => {
  const out = []; let x = i % RN + dx, y = (i / RN | 0) + dy;
  while (x >= 0 && y >= 0 && x < RN && y < RN) { out.push(y * RN + x); x += dx; y += dy; }
  return out;
}));
const sees = (s, i) => { let n = 1; for (const ray of RAYS[i]) for (const j of ray) { if (s[j]) break; n++; } return n; };
const touching = (a, b) => Math.abs(a % RN - b % RN) + Math.abs((a / RN | 0) - (b / RN | 0)) === 1;
const RODS = 7;
function reactorWon(p, s) {
  const on = [...Array(36).keys()].filter(i => s[i]);
  return on.length === RODS && p.clues.every(([i, v]) => !s[i] && sees(s, i) === v) && !on.some(i => on.some(j => touching(i, j)));
}
function reactorSolutions(p) {
  const found = [], s = Array(36).fill(0), banned = new Set(p.clues.map(c => c[0]));
  const walk = (from, left, placed) => {
    if (found.length > 1) return;
    for (const [i, v] of p.clues) if (sees(s, i) < v) return;
    if (!left) { if (p.clues.every(([i, v]) => sees(s, i) === v)) found.push(s.slice()); return; }
    for (let i = from; i <= 36 - left; i++) {
      if (banned.has(i) || placed.some(j => touching(i, j))) continue;
      s[i] = 1; walk(i + 1, left - 1, [...placed, i]); s[i] = 0;
    }
  };
  walk(0, RODS, []);
  return found;
}
function genReactor(r) {
  const truth = Array(36).fill(0), rods = [];
  for (const i of shuffled(r, [...Array(36).keys()])) if (rods.length < RODS && !rods.some(j => touching(i, j))) { rods.push(i); truth[i] = 1; }
  if (rods.length < RODS) return null;
  const p = { clues: shuffled(r, [...Array(36).keys()].filter(i => !truth[i])).slice(0, 9).map(i => [i, sees(truth, i)]), solution: truth };
  if (reactorSolutions(p).length !== 1) return null;
  for (const c of p.clues.slice()) { const keep = p.clues; p.clues = keep.filter(x => x !== c); if (reactorSolutions(p).length !== 1) p.clues = keep; }
  return p;
}

// ---------------- Stufe 2 und 3: dieselben Rätsel mit je einer neuen Regel
// Rohre, Stufe 2: gekoppelte Ventile drehen sich gemeinsam.
function genPipesLinked(r) {
  const p = genPipes(r);
  if (!p) return null;
  const spots = shuffled(r, [...Array(N * N).keys()].filter(i => p.solution[i] !== 15));
  const links = [[spots[0], spots[1]], [spots[2], spots[3]]];
  for (const [a, b] of links) {
    const k = 1 + int(r, 3);
    for (const i of [a, b]) { let m = p.solution[i]; for (let t = 0; t < k; t++) m = turn(m); p.start[i] = m; }
  }
  return pipesWon(p.start) ? null : { start: p.start, solution: p.solution, links };
}
// Kleinste Zahl an Drehungen bis zur Lösung.
function pipeTurns(start, solution) {
  return start.reduce((sum, m, i) => { let k = 0; while (m !== solution[i]) { m = turn(m); k++; } return sum + k; }, 0);
}
// Stufe 3: nur wenige Drehungen (die nötigen und zwei zur Reserve).
function genPipesCounted(r) {
  const p = genPipes(r);
  return p && { ...p, turns: pipeTurns(p.start, p.solution) + 2 };
}
// Fällplan mit Regeln: `keep` muss stehen bleiben, bei `wind` jede Richtung nur einmal.
function fellRuled(cells, blows, keep, wind, used = []) {
  const left = treesLeft(cells);
  if (left.every(k => +k === keep)) return [];
  if (!blows) return null;
  for (const i of left) for (let d = 0; d < 4; d++) {
    if (+i === keep || (wind && used.includes(d))) continue;
    const res = fell(cells, +i, d);
    if (!res || (keep >= 0 && !res.cells[keep])) continue;
    const rest = fellRuled(res.cells, blows - 1, keep, wind, [...used, d]);
    if (rest) return [[+i, d], ...rest];
  }
  return null;
}
function genTreesOld(r) {
  const p = genTrees(r);
  if (!p) return null;
  for (const k of shuffled(r, treesLeft(p.cells))) {
    const keep = +k, solution = fellRuled(p.cells, 3, keep, false);
    if (solution && !fellRuled(p.cells, 2, keep, false)) return { cells: p.cells, blows: 3, keep, solution };
  }
  return null;
}
function genTreesWind(r) {
  const p = genTrees(r);
  const solution = p && fellRuled(p.cells, 3, -1, true);
  return solution ? { cells: p.cells, blows: 3, wind: true, solution } : null;
}
// Wippe: keine zwei Steine auf benachbarten Kerben. Die Regel muss etwas ändern.
const apart = (fixed, put) => {
  const all = [...Object.keys(fixed), ...Object.keys(put)].map(Number);
  return Object.keys(put).every(a => all.every(b => Math.abs(a - b) !== 1));
};
function genSeesawApart(r, stones, weighted) {
  const n = shuffled(r, NOTCH), fixed = {};
  for (let k = 0; k < weighted; k++) fixed[n[k]] = 2 + int(r, 7);
  const tray = shuffled(r, [1, 2, 3, 4, 5, 6, 7, 8, 9]).slice(0, stones);
  const all = seesawSolutions({ fixed, tray }), found = all.filter(put => apart(fixed, put));
  return found.length === 1 && all.length > 1 ? { fixed, tray, solution: found[0], apart: true } : null;
}
const genSeesaw2 = r => genSeesawApart(r, 3, 3);
const genSeesaw3 = r => genSeesawApart(r, 4, 2);

// Zahnräder, Stufe 2 und 3: gleich große Räder dürfen sich nicht berühren.
const wheelsOf = (p, put) => [p.motor, p.saw, ...p.pegs.flatMap((q, i) => put[i] ? [{ x: q.x, y: q.y, r: put[i] }] : [])];
const unlike = wheels => wheels.every((a, i) => wheels.every((b, j) => j <= i || a.r !== b.r || Math.abs(dist(a, b) - a.r - b.r) > 0.08));
function gearRuled(p) {
  const found = new Map(), put = p.pegs.map(() => 0);
  let plain = 0;
  const walk = (from, tray) => {
    if (found.size > 1) return;
    if (p.tray.length - tray.length === p.need) {
      if (gearWon(p, put)) { plain++; if (unlike(wheelsOf(p, put))) found.set(put.join(), put.slice()); }
      return;
    }
    for (let i = from; i < p.pegs.length; i++) for (const size of new Set(tray)) {
      const me = { x: p.pegs[i].x, y: p.pegs[i].y, r: size };
      if (wheelsOf(p, put).some(o => dist(o, me) < o.r + size - 0.08)) continue;
      put[i] = size;
      const rest = tray.slice(); rest.splice(rest.indexOf(size), 1);
      walk(i + 1, rest);
      put[i] = 0;
    }
  };
  walk(0, p.tray);
  return { solutions: [...found.values()], plain };
}
function genGearsUnlike(r, need) {
  const motor = { x: 2.2, y: 2.4 + r() * 5.8, r: 1.5 }, chain = [motor];
  const inside = g => g.x - g.r > 0 && g.x + g.r < GW && g.y - g.r > 0 && g.y + g.r < GH;
  for (let k = 0; k <= need; k++) {
    const prev = chain[chain.length - 1];
    const sizes = (k === need ? [1.5] : [1, 1.5, 2]).filter(s => s !== prev.r);
    if (!sizes.length) return null;
    const size = sizes[int(r, sizes.length)], a = [-75, -45, -20, 0, 20, 45, 75][int(r, 7)] * Math.PI / 180;
    const g = { x: prev.x + Math.cos(a) * (prev.r + size), y: prev.y + Math.sin(a) * (prev.r + size), r: size };
    if (!inside(g) || chain.slice(0, -1).some(o => dist(o, g) < o.r + g.r + 0.3)) return null;
    chain.push(g);
  }
  const saw = chain.pop(), used = chain.slice(1);
  if (saw.x < 10) return null;
  const pegs = used.map(g => ({ x: g.x, y: g.y }));
  for (let t = 0; t < 200 && pegs.length < 10; t++) {
    const q = { x: 2 + r() * 13, y: 1.5 + r() * 7.6 };
    if ([motor, saw].every(o => dist(o, q) > o.r + 1) && pegs.every(o => dist(o, q) > 1.7)) pegs.push(q);
  }
  const order = shuffled(r, pegs.map((_, i) => i));
  const p = { motor, saw, need, pegs: order.map(i => pegs[i]), tray: [...used.map(g => g.r), [1, 1.5, 2][int(r, 3)]].sort() };
  p.solution = order.map(i => i < used.length ? used[i].r : 0);
  p.want = train([motor, saw, ...used]).spin[1];
  if (!gearWon(p, p.solution) || !unlike(wheelsOf(p, p.solution))) return null;
  return gearRuled(p).solutions.length === 1 ? { ...p, unlike: true } : null;
}
const genGears2 = r => genGearsUnlike(r, 4);
const genGears3 = r => genGearsUnlike(r, 5);
// Blumenzucht, Stufe 2 und 3: keine Blume mit sich selbst; bei 3 keine Kreuzung übrig.
function breedApart(start, target, max) {
  let level = [start];
  for (let d = 1; d <= max; d++) {
    const next = [];
    for (const have of level) for (let i = 0; i < have.length; i++) for (let j = i + 1; j < have.length; j++)
      for (const kid of cross(have[i], have[j])) {
        if (looks(kid) === target) return d;
        if (!have.some(f => FLOWER_KEY(f) === FLOWER_KEY(kid))) next.push([...have, kid]);
      }
    level = next;
  }
  return 0;
}
function genGardenApart(r, spare) {
  const any = () => ({ c: int(r, 3), t: int(r, 3) });
  const start = [any(), any()], want = any(), target = looks(want);
  if (start.some(f => looks(f) === target)) return null;
  const depth = breedApart(start, target, 3);
  return depth >= 2 && (spare || depth === 3 || r() < 0.2) ? { start, target, crosses: depth + spare, depth, apart: true } : null;
}
const genGarden2 = r => genGardenApart(r, 1);
const genGarden3 = r => genGardenApart(r, 0);

if (typeof module !== "undefined") module.exports = { gearRuled, unlike, wheelsOf, genGears2, genGears3, breedApart, genGarden2, genGarden3, genPipesLinked, genPipesCounted, pipeTurns, fellRuled, genTreesOld, genTreesWind, apart, genSeesaw2, genSeesaw3, seeded, retry, genPipes, pipesWon, pipeSolutions, turn, genGears, gearWon, gearSolutions, genCannon, fly, aim, genLight, lightWon, lightSolutions, genTrees, fell, fellPlan, treesLeft, genSeesaw, seesawSolutions, genGarden, breedDepth, genSonar, sonarRun, genMolecule, moleculeSolutions, moleculeWon, genRotor, rotorSolutions, rotorWon, genCircuit, circuitSolutions, circuitWon, genDrone, flight, shortest, genReactor, reactorSolutions, reactorWon };
