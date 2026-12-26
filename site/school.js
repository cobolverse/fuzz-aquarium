// The school: who agrees on what, and where each fish swims. No DOM, so
// tools/snapshot.mjs lays the tank out exactly as the page does.

export const CODES = { same: 0, DIFF: 1, CRASH: 2, BROKEN: 3, REJECT: 4, skip: 5 };
export const WORDS = { same: "agrees", DIFF: "printed something else", CRASH: "crashed", BROKEN: "couldn't build its own code", REJECT: "refused it", skip: "nothing to compare" };
// The bands' colours, as SCALES.cob paints them, tail to head.
export const COLOURS = ["#4f9eff", "#ff8a3d", "#4fd98c", "#c77dff"];
export const MAX_FISH = 256;

export const verdict = (f, c) => f.verdicts[c.id]?.v ?? "skip";

/** The tank from aquarium.json: the compilers, the fish with their paths,
 *  and the two tables FISH.cob reads. */
export function layout(data) {
  const compilers = data.compilers.slice(0, 4);
  const school = data.fish.slice(0, MAX_FISH);
  const agreed = (f) => compilers.filter((c) => verdict(f, c) === "same").length;
  const sick = (f) => compilers.some((c) => ["DIFF", "CRASH"].includes(verdict(f, c)));
  const gold = (f) => agreed(f) === compilers.length;

  // a school for each way of agreeing: all-agree near the light, the
  // troubled ones deeper down, each school swimming together
  const hash = (n) => { const x = Math.sin(n * 12.9898 + 78.233) * 43758.5453; return x - Math.floor(x); };
  const groups = new Map();
  for (const f of school) {
    const s = compilers.map((c) => verdict(f, c)).join();
    if (!groups.has(s)) groups.set(s, []);
    groups.get(s).push(f);
  }
  const order = [...groups.values()].sort((a, b) => agreed(b[0]) - agreed(a[0]) || b.length - a.length);
  const lines = school.map((f) => f.lines), short = Math.min(...lines), long = Math.max(...lines);
  let slot = 0;
  order.forEach((fish, g) => {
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
  const summary = (f) => gold(f) ? "all four agree"
    : compilers.filter((c) => verdict(f, c) !== "same").map((c) => `${c.label} ${WORDS[verdict(f, c)]}`).join(", ");
  return { compilers, school, PATHS, MARKS, agreed, sick, gold, summary, groups: order.length };
}
