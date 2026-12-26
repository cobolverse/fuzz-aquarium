# Fuzz Aquarium

[crustsmith](https://github.com/cobolverse/crustsmith) writes random COBOL programs. Four compilers compile and run each one, and every program swims in the tank as a fish, coloured by which compilers printed exactly what GnuCOBOL 3.2 printed.

![The tank: 120 fish over sand and kelp, the gold-tailed ones near the light and the red-banded ones deeper down](docs/tank.png)

Everything that moves is COBOL. The water, the fish and the bubbles are COBOL programs in [`site/cob/`](site/cob/), compiled to shaders by [cobgl](https://github.com/cobolverse/cobgl) as the page loads.

## Reading a fish

A fish's body has a band for each compiler, tail to head:

| Band | Compiler | Colour when it agrees with GnuCOBOL 3.2 |
|---|---|---|
| 1 | gcobol 16 | blue |
| 2 | [cobol2rust](https://github.com/cobolverse/cobol2rust) | orange |
| 3 | [ferrobol](https://github.com/cobolverse/ferrobol) | green |
| 4 | [ourobol](https://github.com/cobolverse/ourobol) | violet |

A band that isn't its compiler's colour says what went wrong: pulsing red when the compiler printed something else, charcoal with embers when the program crashed or ran out of time, brown when the compiler wrote code it couldn't build, and a pale ghost when it refused the program. When all four agree the tail and fin turn gold. A fish that any compiler printed something else for, or crashed on, has a red eye and a twitch.

Fish that agree the same way swim together as a school: the all-gold school near the light, the troubled ones deeper down. Bigger fish are longer programs.

Click a fish for its program, GnuCOBOL's output and, for each compiler that disagreed, its output beside GnuCOBOL's with the lines that differ marked. Click a compiler in the legend to fade every fish it agrees on. `#seed=N` in the address opens that fish. "List every fish" shows the whole school as a list, which is also what a browser without WebGL 2 gets.

## What swims

`school/` writes the programs, with crustsmith as a library. Every program is drawn from what all four compilers should accept: the intersection of crustsmith's compat profiles for cobol2rust, ferrobol and ourobol, minus what crustsmith-diff leaves out for gcobol's known bugs, with the implementation-defined forms off. So a band that isn't its compiler's colour is a real disagreement about a program every compiler claims to take, not a feature one of them hasn't got yet.

`tools/swim.py` compiles and runs every program with every compiler, the way `crustsmith-diff` does (cobolverse/crustsmith `src/bin/diff.rs`), and writes `aquarium.json`: each program's source, GnuCOBOL's output, and each compiler's verdict, with its own output when it differs.

| Verdict | Means |
|---|---|
| same | printed what GnuCOBOL printed (lines compared with trailing blanks removed) |
| DIFF | compiled and ran, and printed something else |
| CRASH | compiled, then exited non-zero or ran out of time |
| BROKEN | wrote Rust or C that its own back end can't build |
| REJECT | refused the program |
| skip | GnuCOBOL itself failed on it, so there is nothing to compare |

## Refreshing the tank

[`.github/workflows/aquarium.yml`](.github/workflows/aquarium.yml) builds every compiler at its main, writes a school, swims it and builds the page. Pushes and pull requests swim seeds 1 to 120, so their tanks compare. The nightly run takes a fresh school every day (1000 seeds a day since 1970), so the tank restocks itself. Each run keeps its tank as the `aquarium` artifact.

The page is published by the same workflow, and only when the repository variable `PUBLISH` is `true`:

1. Settings → Pages → Source: GitHub Actions (a private repository needs a plan with private Pages; otherwise make the repository public first).
2. Settings → Secrets and variables → Actions → Variables: `PUBLISH` = `true`.
3. Run the Aquarium workflow on main, or wait for the nightly one.

## Running it yourself

```sh
cargo build --release --manifest-path school/Cargo.toml
school/target/release/school 120 1 programs           # seeds 1-120
COBOL2RUST=path/to/cobol2rust.py FERROBOL=path/to/ferrobol OUROBOL=path/to/ourobol GCOBOL=gcobol-16 \
  python3 -I tools/swim.py programs --out aquarium.json
tools/build-site.sh _site aquarium.json                # adds cobgl at tools/cobgl.rev
node tools/check.mjs _site                             # what CI checks
python3 -m http.server -d _site
```

`site/data/aquarium.json` is the tank from the last run that was committed, so `tools/build-site.sh _site` with no second argument serves it.

## The COBOL

| Program | What it does |
|---|---|
| [`WATER.cob`](site/cob/WATER.cob) | a pixel program: the light from the top, caustics, kelp and sand |
| [`FISH.cob`](site/cob/FISH.cob) | a vertex program: six corners per fish, one instance per crustsmith program, from the tables `PATHS` and `MARKS` |
| [`SWIM.cob`](site/cob/SWIM.cob) | where a fish is at a given moment. FISH calls it on the GPU, and the page compiles it to JavaScript to find the fish you click |
| [`SCALES.cob`](site/cob/SCALES.cob) | a pixel program: the fish's body, bands, eye, fins, tail and the halo of the one you picked |
| [`RISE.cob`](site/cob/RISE.cob), [`POP.cob`](site/cob/POP.cob) | bubbles, as points |

`node tools/snapshot.mjs _site tank.png [CLOCK] [WIDTH] [HEIGHT]` draws the tank on the CPU with the same COBOL, compiled by cobgl to JavaScript, and the same layout (`site/school.js`), so the picture can be checked without a browser. CI draws one on every run; `docs/tank.png` is one of them.

cobgl is pinned in `tools/cobgl.rev` and copied into the page when it's built, since it has no build step of its own.
