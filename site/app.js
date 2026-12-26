// Fuzz Aquarium: one fish for each crustsmith program in data/aquarium.json.
// The water, the fish and the bubbles are COBOL (cob/), compiled to shaders
// by cobgl as the page loads. The fish's path is one COBOL program, SWIM,
// linked into the vertex shader and also compiled to JavaScript here, so a
// click finds the fish that is really under it.

import { compile } from "./cobgl/cobgl.js";
import { createStage } from "./cobgl/stage.js";

const $ = (s) => document.querySelector(s);
const esc = (s) => String(s ?? "").replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const cob = async (name) => (await fetch(`cob/${name}.cob`)).text();

const CODES = { same: 0, DIFF: 1, CRASH: 2, BROKEN: 3, REJECT: 4, skip: 5 };
const WORDS = { same: "agrees", DIFF: "printed something else", CRASH: "crashed", BROKEN: "couldn't build its own code", REJECT: "refused it", skip: "nothing to compare" };
// The bands' colours, as SCALES.cob paints them, tail to head.
const COLOURS = ["#4f9eff", "#ff8a3d", "#4fd98c", "#c77dff"];
const MAX_FISH = 256;

const [data, sources] = await Promise.all([
  fetch("data/aquarium.json").then((r) => r.json()),
  Promise.all(["WATER", "FISH", "SCALES", "SWIM", "RISE", "POP"].map(cob)),
]);
const [WATER, FISH, SCALES, SWIM, RISE, POP] = sources;
const compilers = data.compilers.slice(0, 4);
const school = data.fish.slice(0, MAX_FISH);

/* ---- who agrees on what */
const verdict = (f, c) => f.verdicts[c.id]?.v ?? "skip";
const agreed = (f) => compilers.filter((c) => verdict(f, c) === "same").length;
const sick = (f) => compilers.some((c) => ["DIFF", "CRASH"].includes(verdict(f, c)));
const gold = (f) => agreed(f) === compilers.length;

/* ---- where each fish swims: a school for each way of agreeing */
const hash = (n) => { const x = Math.sin(n * 12.9898 + 78.233) * 43758.5453; return x - Math.floor(x); };
const signature = (f) => compilers.map((c) => verdict(f, c)).join();
const groups = new Map();
for (const f of school) { const s = signature(f); if (!groups.has(s)) groups.set(s, []); groups.get(s).push(f); }
// all-agree near the light, the troubled ones deeper down
const order = [...groups.entries()].sort(([, a], [, b]) => agreed(b[0]) - agreed(a[0]) || b.length - a.length);
const lines = school.map((f) => f.lines);
const [short, long] = [Math.min(...lines), Math.max(...lines)];
let slot = 0;
order.forEach(([, fish], g) => {
  const dir = g % 2 ? -1 : 1, pace = 0.035 + 0.03 * hash(g + 1), spread = Math.min(1, fish.length / 30), base = hash(g * 7 + 3);
  for (const f of fish) {
    f.lane = 0.03 + 0.94 * (1 - (slot + 0.5) / school.length);
    f.speed = dir * pace * (0.9 + 0.2 * hash(f.seed));
    f.phase = (base + spread * hash(f.seed * 3 + 1)) % 1;
    f.size = 0.8 + 0.55 * (long > short ? (f.lines - short) / (long - short) : 0.5);
    slot++;
  }
});
const PATHS = new Float32Array(MAX_FISH * 4), MARKS = new Float32Array(MAX_FISH * 4).fill(5);
school.forEach((f, i) => {
  PATHS.set([f.lane, f.speed, f.phase, f.size], i * 4);
  compilers.forEach((c, k) => { MARKS[i * 4 + k] = CODES[verdict(f, c)]; });
});

/* ---- SWIM on the CPU, for finding a fish */
const swim = new Function(compile(SWIM, { target: "js", file: "SWIM" }).code)();
function whereIs(f, clock) {
  Object.assign(swim.L, { SWIM_CLOCK: clock, SWIM_LANE: f.lane, SWIM_SPEED: f.speed, SWIM_PHASE: f.phase, SWIM_SICK: sick(f) ? 1 : 0 });
  swim.RUN();
  return { x: swim.L.SWIM_X, y: swim.L.SWIM_Y };
}

/* ---- the stage */
const canvas = $("#tank");
let stage = null, chosen = -1, lit = 0;
try {
  stage = createStage(canvas, { programs: { SWIM }, pixelRatio: Math.min(devicePixelRatio, 1.5) });
  const r = stage.edit([
    { name: "WATER", pixel: WATER, file: "WATER" },
    { name: "FISH", vertex: FISH, vertexFile: "FISH", pixel: SCALES, file: "SCALES", mode: "triangles", count: 6, instances: school.length, blend: "over" },
    { name: "BUBBLES", vertex: RISE, vertexFile: "RISE", pixel: POP, file: "POP", mode: "points", count: 90, blend: "over" },
  ]);
  if (!r.ok) throw new Error(`${r.error.file} line ${r.error.line}: ${r.error.message}`);
} catch (e) {
  stage = null;
  $("#nogpu").hidden = false;
  $("#nogpu").textContent = `The tank needs WebGL 2 to draw (${e.message}). Every fish is still in the list.`;
  document.body.classList.add("nogpu");
}
const t0 = performance.now();
const clock = () => (performance.now() - t0) / 1000;
function draw() {
  if (!stage) return;
  stage.frame({ CLOCK: clock(), CHOSEN: chosen, LIT: lit, PATHS, MARKS });
  requestAnimationFrame(draw);
}
requestAnimationFrame(draw);
window.__aquarium = { school, compilers, whereIs, clock, open: (i) => openFish(i), get stage() { return stage; } };

/* ---- the words around the tank */
const nGold = school.filter(gold).length, nSick = school.filter(sick).length;
$("#counts").innerHTML = `<b>${school.length}</b> fish · <b class="g">${nGold}</b> with a golden tail · <b class="r">${nSick}</b> that a compiler printed something else for, or crashed on`;
$("#compilers").innerHTML = compilers.map((c, k) => {
  const t = c.tally ?? {}, bad = (t.DIFF ?? 0) + (t.CRASH ?? 0) + (t.BROKEN ?? 0);
  return `<li><button type="button" data-lit="${k + 1}" aria-pressed="false" title="Fade the fish ${esc(c.label)} agrees on">
    <i class="swatch" style="background:${COLOURS[k]}"></i><span class="name">${esc(c.label)}</span>
    <span class="tally">${t.same ?? 0} agree${bad ? `, <b>${bad}</b> wrong` : ""}${t.REJECT ? `, ${t.REJECT} refused` : ""}</span></button></li>`;
}).join("");
$("#compilers").addEventListener("click", (e) => {
  const b = e.target.closest("[data-lit]");
  if (!b) return;
  const k = +b.dataset.lit;
  lit = lit === k ? 0 : k;
  for (const x of document.querySelectorAll("[data-lit]")) x.setAttribute("aria-pressed", String(+x.dataset.lit === lit));
});
const day = data.made ? new Date(data.made).toISOString().slice(0, 10) : "";
$("#made").innerHTML = `Seeds ${data.seeds?.join("–") ?? ""}, swum ${esc(day)}${data.run ? ` in <a href="${esc(data.run)}">this run</a>` : ""} · drawn by <a href="https://github.com/cobolverse/cobgl">cobgl</a>`;

/* ---- finding a fish */
const tip = document.createElement("div");
tip.id = "tip"; tip.hidden = true; document.body.append(tip);
function fishAt(ev) {
  const r = canvas.getBoundingClientRect(), px = ((ev.clientX - r.left) / r.width) * 2 - 1, py = 1 - ((ev.clientY - r.top) / r.height) * 2, t = clock();
  let best = -1, near = 1;
  school.forEach((f, i) => {
    const at = whereIs(f, t), half = f.size * 0.075, hx = half * 1.15 * r.height / r.width, hy = half * 0.62;
    const d = ((px - at.x) / hx) ** 2 + ((py - at.y) / hy) ** 2;
    if (d < near) { near = d; best = i; }
  });
  return best;
}
const summary = (f) => gold(f) ? "all four agree" : compilers.filter((c) => verdict(f, c) !== "same").map((c) => `${c.label} ${WORDS[verdict(f, c)]}`).join(", ");
canvas.addEventListener("pointermove", (ev) => {
  const i = fishAt(ev);
  canvas.style.cursor = i < 0 ? "" : "pointer";
  if (i < 0 || ev.pointerType === "touch") { tip.hidden = true; return; }
  const f = school[i];
  tip.hidden = false;
  tip.style.left = `${ev.clientX + 14}px`; tip.style.top = `${ev.clientY + 14}px`;
  tip.innerHTML = `<b>Seed ${f.seed}</b> · ${esc(summary(f))}`;
});
canvas.addEventListener("pointerleave", () => { tip.hidden = true; });
canvas.addEventListener("click", (ev) => { const i = fishAt(ev); if (i >= 0) openFish(i); });

/* ---- the card */
let tab = "program";
function openFish(i) {
  chosen = i;
  const f = school[i];
  $("#card").hidden = false;
  $("#card-title").textContent = `Seed ${f.seed}`;
  $("#card-sub").textContent = `${f.program} · ${f.lines} lines · ${summary(f)}`;
  $("#verdicts").innerHTML = compilers.map((c, k) => {
    const v = f.verdicts[c.id] ?? { v: "skip" };
    return `<li class="v-${v.v.toLowerCase()}"><i class="swatch" style="background:${COLOURS[k]}"></i><b>${esc(c.label)}</b> ${esc(WORDS[v.v])}${v.detail ? `<small>${esc(v.detail)}</small>` : ""}</li>`;
  }).join("");
  const tabs = [["program", "Program"], ["reference", "GnuCOBOL 3.2"],
    ...compilers.filter((c) => !["same", "skip"].includes(verdict(f, c))).map((c) => [c.id, c.label])];
  if (!tabs.some(([id]) => id === tab)) tab = tabs.find(([id]) => compilers.some((c) => c.id === id))?.[0] ?? "program";
  $("#tabs").innerHTML = tabs.map(([id, label]) => `<button type="button" role="tab" data-tab="${id}" aria-selected="${id === tab}">${esc(label)}</button>`).join("");
  showPane(f);
  $("#again").innerHTML = `Make this program again: <code>cargo run --release --manifest-path school/Cargo.toml -- 1 ${f.seed} out</code>`;
  history.replaceState(null, "", `#seed=${f.seed}`);
}
function numbered(text, marks = new Set()) {
  return `<ol class="code">${String(text ?? "").split("\n").map((l, n) => `<li${marks.has(n) ? ' class="hit"' : ""}>${esc(l) || " "}</li>`).join("")}</ol>`;
}
function showPane(f) {
  const pane = $("#pane"), ref = f.reference ?? "";
  if (tab === "program") pane.innerHTML = numbered(f.source.replace(/\n$/, ""));
  else if (tab === "reference") pane.innerHTML = f.reference_error ? `<p class="said">${esc(f.reference_error)}</p>` : numbered(ref);
  else {
    const c = compilers.find((x) => x.id === tab), v = f.verdicts[c.id];
    if (v.out === undefined) { pane.innerHTML = `<p class="said">${esc(v.detail)}</p>`; return; }
    const want = ref.split("\n"), got = v.out.split("\n"), n = Math.max(want.length, got.length), rows = [];
    for (let k = 0; k < n; k++) {
      const a = want[k], b = got[k], hit = a !== b;
      rows.push(`<tr${hit ? ' class="hit"' : ""}><th>${k + 1}</th><td>${a === undefined ? "<i>end</i>" : esc(a) || " "}</td><td>${b === undefined ? "<i>end</i>" : esc(b) || " "}</td></tr>`);
    }
    pane.innerHTML = `<p class="said">${esc(v.detail)}</p><table class="side"><thead><tr><th></th><th>GnuCOBOL 3.2</th><th>${esc(c.label)}</th></tr></thead><tbody>${rows.join("")}</tbody></table>`;
    pane.querySelector("tr.hit")?.scrollIntoView({ block: "center" });
  }
}
$("#tabs").addEventListener("click", (e) => {
  const b = e.target.closest("[data-tab]");
  if (!b || chosen < 0) return;
  tab = b.dataset.tab;
  for (const x of document.querySelectorAll("[data-tab]")) x.setAttribute("aria-selected", String(x === b));
  showPane(school[chosen]);
});
const step = (d) => { if (chosen >= 0) openFish((chosen + d + school.length) % school.length); };
$("#prev").addEventListener("click", () => step(-1));
$("#next").addEventListener("click", () => step(1));
function closeCard() { $("#card").hidden = true; chosen = -1; history.replaceState(null, "", location.pathname); }
document.addEventListener("click", (e) => {
  const c = e.target.closest("[data-close]");
  if (!c) return;
  if (c.dataset.close === "card") closeCard(); else toggleList(false);
});
document.addEventListener("keydown", (e) => {
  if (e.target.closest("select")) return;
  if (e.key === "Escape") { if (!$("#card").hidden) closeCard(); else toggleList(false); }
  if (e.key === "ArrowRight") step(1);
  if (e.key === "ArrowLeft") step(-1);
});

/* ---- the list, for every fish at once (and for a browser with no GPU) */
function toggleList(open) {
  $("#school").hidden = !open;
  $("#list-toggle").setAttribute("aria-expanded", String(open));
}
$("#list-toggle").addEventListener("click", () => toggleList($("#school").hidden));
function fillRows() {
  const which = $("#filter").value;
  $("#rows").innerHTML = school.map((f, i) => [f, i]).filter(([f]) => which === "all" || (which === "sick" ? sick(f) : which === "gold" ? gold(f) : true))
    .map(([f, i]) => `<li><button type="button" data-fish="${i}"><b>Seed ${f.seed}</b>
      <span class="chips">${compilers.map((c, k) => `<i class="chip v-${verdict(f, c).toLowerCase()}" style="--c:${COLOURS[k]}" title="${esc(c.label)}: ${esc(WORDS[verdict(f, c)])}"></i>`).join("")}</span>
      <span class="what">${esc(summary(f))}</span></button></li>`).join("") || "<li class='none'>No fish like that in this tank.</li>";
}
$("#filter").addEventListener("change", fillRows);
$("#rows").addEventListener("click", (e) => { const b = e.target.closest("[data-fish]"); if (b) openFish(+b.dataset.fish); });
fillRows();
if (!stage) toggleList(true);

const m = location.hash.match(/seed=(\d+)/);
if (m) { const i = school.findIndex((f) => f.seed === +m[1]); if (i >= 0) openFish(i); }
