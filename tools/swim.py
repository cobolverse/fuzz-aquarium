#!/usr/bin/env python3
"""Run every program of the school through every compiler: the tank's data.

  swim.py PROGRAMS_DIR --out site/data/aquarium.json [--compilers gcobol,cobol2rust,ferrobol,ourobol]
          [--jobs N] [--run-url URL] [--crustsmith COMMIT]

Each program is compiled and run by GnuCOBOL (the reference) and by each
compiler under test, the way crustsmith-diff does it (src/bin/diff.rs in
cobolverse/crustsmith), and each compiler gets one verdict per program:

  same     printed what GnuCOBOL printed
  DIFF     compiled and ran, and printed something else
  CRASH    compiled, then exited non-zero or ran out of time
  BROKEN   wrote code that its own back end can't build
  REJECT   refused the program
  skip     GnuCOBOL itself failed on it, so there is nothing to compare

Output is compared line by line with trailing blanks removed. A compiler's own
output is kept only when it isn't the same as GnuCOBOL's.

The tools come from the environment, as crustsmith-diff reads them:
  COBC GCOBOL COBOL2RUST (path to cobol2rust.py) FERROBOL OUROBOL (a checkout
  with build/ouro) PYTHON RUSTC CC, and COMMIT_<COMPILER> for the commit to show.
"""
import argparse
import concurrent.futures as cf
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

COMPILE_SECS = 120
RUN_SECS = 15
KEEP_LINES = 400
KEEP_BYTES = 24_000

LABELS = {
    "gcobol": "gcobol 16",
    "cobol2rust": "cobol2rust",
    "ferrobol": "ferrobol",
    "ourobol": "ourobol",
}
HOMES = {
    "gcobol": "https://gcc.gnu.org/onlinedocs/gcobol/",
    "cobol2rust": "https://github.com/cobolverse/cobol2rust",
    "ferrobol": "https://github.com/cobolverse/ferrobol",
    "ourobol": "https://github.com/cobolverse/ourobol",
}

env = os.environ.get
COBC = env("COBC", "cobc")
GCOBOL = env("GCOBOL", "gcobol")
COBOL2RUST = env("COBOL2RUST")
PYTHON = env("PYTHON", "python3")
RUSTC = env("RUSTC", "rustc")
FERROBOL = env("FERROBOL", "ferrobol")
OUROBOL = env("OUROBOL")
CC = env("CC", "cc")


class Ran:
    def __init__(self, code, out, err, timed_out=False):
        self.code, self.out, self.err, self.timed_out = code, out, err, timed_out

    def ok(self):
        return self.code == 0 and not self.timed_out

    def describe(self):
        if self.timed_out:
            return "timed out"
        if self.code < 0:
            return f"killed by signal {-self.code}"
        return f"exit {self.code}"


def run(cmd, cwd, secs):
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, timeout=secs)
        return Ran(p.returncode, p.stdout, p.stderr)
    except subprocess.TimeoutExpired as e:
        return Ran(-9, e.stdout or b"", e.stderr or b"", True)
    except OSError as e:
        return Ran(127, b"", str(e).encode())


def text(b):
    return b.decode("utf-8", "replace")


def first_lines(s, n, strip=""):
    if strip:
        s = s.replace(strip, "")
    lines = [l for l in s.splitlines() if l.strip()]
    i = next((k for k, l in enumerate(lines) if "internal compiler error" in l), None)
    if i is not None:
        lines = lines[i:]
    return " | ".join(lines[:n])


def normalize(b):
    v = [l.rstrip(" \r") for l in text(b).splitlines()]
    while v and not v[-1]:
        v.pop()
    return v


def keep(lines):
    """A compiler's output, cut to a size a page can carry."""
    s = "\n".join(lines[:KEEP_LINES])
    if len(s) > KEEP_BYTES:
        s = s[:KEEP_BYTES]
    cut = len(lines) > KEEP_LINES or len("\n".join(lines)) > KEEP_BYTES
    return s + ("\n... (cut)" if cut else "")


def compile_step(cmd, cwd, what):
    r = run(cmd, cwd, COMPILE_SECS)
    if r.ok():
        return None
    if r.timed_out:
        return f"{what} timed out"
    return first_lines(text(r.err) + text(r.out), 3, strip=str(cwd) + "/") or f"{what}: {r.describe()}"


def run_exe(d, exe):
    rd = d / "run"
    rd.mkdir(exist_ok=True)
    return run([str(exe)], rd, RUN_SECS)


def build_and_run(compiler, src_text, d):
    """("ok", Ran) | ("reject", why) | ("broken", why)"""
    src = d / "prog.cbl"
    src.write_text(src_text)
    exe = d / "prog.exe"
    if compiler == "gnucobol":
        e = compile_step([COBC, "-x", "-o", str(exe), str(src)], d, "cobc")
        return ("reject", e) if e else ("ok", run_exe(d, exe))
    if compiler == "gcobol":
        e = compile_step([GCOBOL, "-o", str(exe), str(src)], d, "gcobol")
        return ("reject", e) if e else ("ok", run_exe(d, exe))
    if compiler == "cobol2rust":
        rs = d / "prog.rs"
        e = compile_step([PYTHON, "-I", COBOL2RUST, str(src), "-o", str(rs)], d, "cobol2rust")
        if e:
            return ("reject", e)
        e = compile_step([RUSTC, "-C", "opt-level=1", "-o", str(exe), str(rs)], d, "rustc")
        if e:
            return ("broken", f"generated Rust does not build: {e}")
        return ("ok", run_exe(d, exe))
    if compiler == "ferrobol":
        # compiles to bytecode and runs it in one step; "compiled ..." on
        # stderr marks a good parse
        rd = d / "run"
        rd.mkdir(exist_ok=True)
        r = run([FERROBOL, str(src)], rd, RUN_SECS)
        err = text(r.err).splitlines()
        if not any(l.startswith("compiled ") for l in err) and not r.timed_out:
            return ("reject", first_lines(text(r.err), 2) or r.describe())
        r.err = "\n".join(l for l in err if not l.startswith("compiled ")).encode()
        return ("ok", r)
    if compiler == "ourobol":
        root = Path(OUROBOL)
        (d / "ouro-in.cob").write_text(src_text)
        e = compile_step([str(root / "build" / "ouro")], d, "ourobol")
        if e:
            return ("reject", e)
        e = compile_step([CC, "-O1", "-w", "-I", str(root / "rt"), "-o", str(exe), str(d / "ouro-out.c")], d, "cc")
        if e:
            return ("broken", f"generated C does not build: {e}")
        return ("ok", run_exe(d, exe))
    raise ValueError(compiler)


def first_difference(want, got, name):
    n = max(len(want), len(got))
    i = next((k for k in range(n) if (want[k] if k < len(want) else None) != (got[k] if k < len(got) else None)), 0)
    w = want[i] if i < len(want) else "<end>"
    g = got[i] if i < len(got) else "<end>"
    return i + 1, f"line {i + 1}: gnucobol {w!r}, {name} {g!r}"


def fish(path, compilers, work):
    src = path.read_text()
    seed = int(path.stem)
    pid = re.search(r"PROGRAM-ID\.\s*([A-Z0-9-]+)", src)
    out = {"seed": seed, "program": pid.group(1) if pid else path.stem, "lines": src.count("\n"), "source": src}
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tmp = Path(tmp)
        (tmp / "gnucobol").mkdir()
        kind, r = build_and_run("gnucobol", src, tmp / "gnucobol")
        if kind != "ok":
            ref_err = f"GnuCOBOL compile: {r}"
        elif not r.ok():
            ref_err = f"GnuCOBOL run: {r.describe()} {first_lines(text(r.err), 1)}"
        else:
            ref_err = None
            want = normalize(r.out)
            out["reference"] = keep(want)
        if ref_err:
            out["reference_error"] = ref_err
        verdicts = {}
        for c in compilers:
            d = tmp / c
            d.mkdir()
            if ref_err:
                verdicts[c] = {"v": "skip", "detail": ref_err}
                continue
            kind, r = build_and_run(c, src, d)
            if kind == "reject":
                verdicts[c] = {"v": "REJECT", "detail": r}
            elif kind == "broken":
                verdicts[c] = {"v": "BROKEN", "detail": r}
            elif not r.ok():
                verdicts[c] = {"v": "CRASH", "detail": f"{r.describe()} {first_lines(text(r.err), 2)}".strip(),
                               "out": keep(normalize(r.out))}
            else:
                got = normalize(r.out)
                if got == want:
                    verdicts[c] = {"v": "same"}
                else:
                    line, detail = first_difference(want, got, c)
                    verdicts[c] = {"v": "DIFF", "detail": detail, "line": line, "out": keep(got)}
        out["verdicts"] = verdicts
    return out


def version(cmd):
    try:
        return text(subprocess.run(cmd, capture_output=True, timeout=30).stdout).splitlines()[0].strip()
    except Exception:
        return ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("programs")
    ap.add_argument("--out", required=True)
    ap.add_argument("--compilers", default="gcobol,cobol2rust,ferrobol,ourobol")
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    ap.add_argument("--run-url", default="")
    ap.add_argument("--crustsmith", default="")
    ap.add_argument("--start", type=int, default=0)
    a = ap.parse_args()
    compilers = [c for c in a.compilers.split(",") if c]
    for c in compilers:
        if c not in LABELS:
            sys.exit(f"unknown compiler {c}")
    if "cobol2rust" in compilers and not COBOL2RUST:
        sys.exit("cobol2rust needs $COBOL2RUST, the path to cobol2rust.py")
    if "ourobol" in compilers and not (OUROBOL and (Path(OUROBOL) / "build" / "ouro").is_file()):
        sys.exit("ourobol needs $OUROBOL, a checkout with build/ouro built by make")
    paths = sorted(Path(a.programs).glob("*.cbl"), key=lambda p: int(p.stem))
    work = Path(tempfile.mkdtemp(prefix="swim-"))
    school = [None] * len(paths)
    with cf.ThreadPoolExecutor(a.jobs) as pool:
        futs = {pool.submit(fish, p, compilers, work): i for i, p in enumerate(paths)}
        for k, f in enumerate(cf.as_completed(futs), 1):
            school[futs[f]] = f.result()
            if k % 10 == 0 or k == len(paths):
                print(f"{k}/{len(paths)} programs", file=sys.stderr)
    shutil.rmtree(work, ignore_errors=True)
    tally = {c: {} for c in compilers}
    for f in school:
        for c, v in f["verdicts"].items():
            tally[c][v["v"]] = tally[c].get(v["v"], 0) + 1
    data = {
        "made": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "run": a.run_url,
        "crustsmith": a.crustsmith,
        "seeds": [school[0]["seed"], school[-1]["seed"]] if school else [],
        "profile": "every compiler's crustsmith compat profile at once, no implementation-defined forms",
        "reference": {"label": "GnuCOBOL 3.2", "version": version([COBC, "--version"])},
        "compilers": [
            {"id": c, "label": LABELS[c], "home": HOMES[c], "commit": env(f"COMMIT_{c.upper()}", ""), "tally": tally[c]}
            for c in compilers
        ],
        "fish": school,
    }
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    Path(a.out).write_text(json.dumps(data, separators=(",", ":")))
    for c in compilers:
        print(f"  {c:<10} " + ", ".join(f"{n} {k}" for k, n in sorted(tally[c].items(), key=lambda x: -x[1])))
    print(f"{len(school)} fish, {Path(a.out).stat().st_size // 1024} KB -> {a.out}")


if __name__ == "__main__":
    main()
