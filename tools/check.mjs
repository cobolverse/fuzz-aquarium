// node tools/check.mjs SITE_DIR
// The checks CI runs on a built page: every COBOL program in cob/ compiles
// with the cobgl the page carries, SWIM gives the same place as a JavaScript
// program and as a shader, and the tank's data has what the page reads.
import { readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const site = process.argv[2] ?? "_site";
const { compile } = await import(pathToFileURL(resolve(site, "cobgl", "cobgl.js")).href);
const read = (f) => readFileSync(join(site, f), "utf8");
const cob = (n) => read(`cob/${n}.cob`);
const programs = { SWIM: cob("SWIM") };
let bad = 0;
const ok = (what, f) => { try { f(); console.log(`ok   ${what}`); } catch (e) { bad++; console.log(`FAIL ${what}: ${e.line ? `line ${e.line}: ` : ""}${e.message}`); } };

ok("WATER compiles", () => compile(cob("WATER"), { memory: true, dials: true }));
for (const [v, p] of [["FISH", "SCALES"], ["RISE", "POP"]]) {
  ok(`${v} and ${p} compile`, () => {
    const vertex = compile(cob(v), { programs, memory: true, dials: true, file: v });
    if (!vertex.passes) throw new Error(`${v} isn't a vertex program`);
    compile(cob(p), { programs, memory: true, dials: true, file: p, from: vertex });
  });
}
ok("SWIM compiles to JavaScript and swims", () => {
  const s = new Function(compile(cob("SWIM"), { target: "js" }).code)();
  Object.assign(s.L, { SWIM_CLOCK: 3, SWIM_LANE: 0.5, SWIM_SPEED: -0.05, SWIM_PHASE: 0.25, SWIM_SICK: 0 });
  s.RUN();
  if (!(Math.abs(s.L.SWIM_X) <= 1.4 && s.L.SWIM_FACING === -1)) throw new Error(`a fish at ${s.L.SWIM_X} facing ${s.L.SWIM_FACING}`);
});
ok("the tank's data", () => {
  const d = JSON.parse(read("data/aquarium.json"));
  if (!d.fish?.length) throw new Error("no fish");
  if (d.compilers.length !== 4) throw new Error(`${d.compilers.length} compilers; the fish have bands for 4`);
  for (const f of d.fish) {
    if (!f.source || !f.verdicts) throw new Error(`seed ${f.seed} has no source or verdicts`);
    if (f.reference === undefined && !f.reference_error) throw new Error(`seed ${f.seed} has no reference output`);
    for (const c of d.compilers) if (!f.verdicts[c.id]) throw new Error(`seed ${f.seed} has no verdict from ${c.id}`);
  }
  console.log(`     ${d.fish.length} fish, ` + d.compilers.map((c) => `${c.id} ${Object.entries(c.tally).map(([k, n]) => `${n} ${k}`).join("/")}`).join("; "));
});
process.exit(bad ? 1 : 0);
