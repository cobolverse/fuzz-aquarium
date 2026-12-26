// node tools/snapshot.mjs SITE_DIR OUT.png [CLOCK] [WIDTH] [HEIGHT] [CHOSEN]
//
// The tank at one moment, drawn on the CPU: the same COBOL the page runs on
// the GPU (WATER, FISH with SWIM, SCALES), compiled by cobgl to JavaScript
// and run for every pixel and every corner, and the same layout (school.js).
// For checking the picture without a browser, and for the README's image.
// Bubbles are left out.
import { readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { deflateSync } from "node:zlib";

const [site = "_site", out = "tank.png", clockArg = "12", wArg = "960", hArg = "540", chosenArg = "-1"] = process.argv.slice(2);
const url = (f) => pathToFileURL(resolve(site, f)).href;
const { compile } = await import(url("cobgl/cobgl.js"));
const { layout } = await import(url("school.js"));
const cob = (n) => readFileSync(resolve(site, `cob/${n}.cob`), "utf8");
const run = (n) => new Function(compile(cob(n), { target: "js", programs: { SWIM: cob("SWIM") } }).code)();
const W = +wArg, H = +hArg, CLOCK = +clockArg, CHOSEN = +chosenArg;
const tank = layout(JSON.parse(readFileSync(resolve(site, "data/aquarium.json"), "utf8")));
const px = new Float32Array(W * H * 3);

// the water, one CALL per pixel (gl_FragCoord: pixel centres, from the bottom)
const water = run("WATER");
Object.assign(water.L, { SCREEN_W: W, SCREEN_H: H, CLOCK });
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  water.L.PIXEL_X = x + 0.5; water.L.PIXEL_Y = y + 0.5; water.RUN();
  const i = (y * W + x) * 3;
  px[i] = water.L.OUT_R; px[i + 1] = water.L.OUT_G; px[i + 2] = water.L.OUT_B;
}

// the fish: six corners each from FISH, two triangles, SCALES per pixel
const fish = run("FISH"), scales = run("SCALES");
Object.assign(fish.L, { SCREEN_W: W, SCREEN_H: H, CLOCK, CHOSEN, LIT: 0 });
tank.PATHS.forEach((v, i) => { const k = ["PATH_LANE", "PATH_SPEED", "PATH_PHASE", "PATH_SIZE"][i % 4]; fish.L[k][Math.floor(i / 4)] = v; });
tank.MARKS.forEach((v, i) => { fish.L[`MARK_${(i % 4) + 1}`][Math.floor(i / 4)] = v; });
scales.L.CLOCK = CLOCK;
const FLAT = ["STRIPE_1", "STRIPE_2", "STRIPE_3", "STRIPE_4", "LOOK_PICKED", "LOOK_DIM", "LOOK_DEPTH", "LOOK_BEND"];
for (let n = 0; n < tank.school.length; n++) {
  const corners = [];
  for (let v = 0; v < 6; v++) {
    fish.L.VERTEX_NO = v; fish.L.INSTANCE_NO = n; fish.RUN();
    corners.push({ x: (fish.L.PLACE_X + 1) / 2 * W, y: (fish.L.PLACE_Y + 1) / 2 * H, u: fish.L.SKIN_U, v: fish.L.SKIN_V });
  }
  for (const k of FLAT) scales.L[k] = fish.L[k];
  for (const [a, b, c] of [[corners[0], corners[1], corners[2]], [corners[3], corners[4], corners[5]]]) {
    const x0 = Math.max(0, Math.floor(Math.min(a.x, b.x, c.x))), x1 = Math.min(W - 1, Math.ceil(Math.max(a.x, b.x, c.x)));
    const y0 = Math.max(0, Math.floor(Math.min(a.y, b.y, c.y))), y1 = Math.min(H - 1, Math.ceil(Math.max(a.y, b.y, c.y)));
    const area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y);
    if (!area) continue;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const pxl = x + 0.5, pyl = y + 0.5;
      const w0 = ((b.x - pxl) * (c.y - pyl) - (c.x - pxl) * (b.y - pyl)) / area;
      const w1 = ((c.x - pxl) * (a.y - pyl) - (a.x - pxl) * (c.y - pyl)) / area;
      const w2 = 1 - w0 - w1;
      if (w0 < 0 || w1 < 0 || w2 < 0) continue;
      scales.L.SKIN_U = w0 * a.u + w1 * b.u + w2 * c.u;
      scales.L.SKIN_V = w0 * a.v + w1 * b.v + w2 * c.v;
      scales.RUN();
      const al = Math.min(1, Math.max(0, scales.L.OUT_A)), i = (y * W + x) * 3;
      px[i] = px[i] * (1 - al) + scales.L.OUT_R * al;
      px[i + 1] = px[i + 1] * (1 - al) + scales.L.OUT_G * al;
      px[i + 2] = px[i + 2] * (1 - al) + scales.L.OUT_B * al;
    }
  }
}

// PNG, top row first
const raw = Buffer.alloc((W * 3 + 1) * H);
for (let y = 0; y < H; y++) {
  raw[y * (W * 3 + 1)] = 0;
  for (let x = 0; x < W * 3; x++) raw[y * (W * 3 + 1) + 1 + x] = Math.round(Math.min(1, Math.max(0, px[(H - 1 - y) * W * 3 + x])) * 255);
}
const crc = (b) => { let c = ~0; for (const v of b) { c ^= v; for (let k = 0; k < 8; k++) c = (c >>> 1) ^ (0xedb88320 & -(c & 1)); } return ~c >>> 0; };
const chunk = (t, d) => { const len = Buffer.alloc(4); len.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([len, td, c]); };
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 2;
writeFileSync(out, Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk("IHDR", ihdr), chunk("IDAT", deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]));
console.log(`${out}: ${W}x${H}, ${tank.school.length} fish at ${CLOCK} s`);
