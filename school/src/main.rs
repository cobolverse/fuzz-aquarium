//! school N START OUTDIR
//!
//! Writes N crustsmith programs, seeds START.., into OUTDIR as SEED.cbl, one
//! program per fish. Each one is drawn from what every compiler in the tank
//! accepts: the intersection of crustsmith's compat profiles (cobol2rust,
//! ferrobol, ourobol) and of what crustsmith-diff leaves out for gcobol, with
//! the implementation-defined forms off. So a fish that a compiler disagrees
//! with is a real disagreement, not a feature the compiler hasn't got yet.
//!
//! The statement budget per seed is picked the way crustsmith-diff picks it.

use crustsmith::{check_program, Feature, Profile};
use rand::{Rng, SeedableRng};
use std::path::PathBuf;

/// What every compiler in the tank should take.
pub fn common() -> Profile {
    let mut p = Profile::default();
    for name in Profile::NAMES {
        let c = Profile::compat(name).expect("crustsmith lists its own profiles");
        p.tables &= c.tables;
        p.files &= c.files;
        p.redefines &= c.redefines;
        p.conditions &= c.conditions;
        p.sort &= c.sort;
        p.omit.extend(c.omit);
    }
    // what crustsmith-diff leaves out for gcobol (known gcobol bugs), and
    // the forms whose output the standard leaves to the implementation
    p.omit.extend([
        Feature::Calls,
        Feature::ClassNames,
        Feature::SizeErrorOrder,
        Feature::ProductSubtraction,
        Feature::Remainder,
        Feature::RefModTail,
        Feature::ImplDefined,
    ]);
    p.omit.sort_by_key(|f| format!("{:?}", f));
    p.omit.dedup();
    p
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.len() != 3 {
        eprintln!("usage: school N START OUTDIR");
        std::process::exit(2);
    }
    let n: u64 = args[0].parse().expect("N: a number");
    let start: u64 = args[1].parse().expect("START: a number");
    let out = PathBuf::from(&args[2]);
    std::fs::create_dir_all(&out).expect("cannot create OUTDIR");
    let prof = common();
    eprintln!("profile: {:?}", prof);
    let mut written = 0;
    for seed in start..start + n {
        let mut rng = rand::rngs::StdRng::seed_from_u64(seed ^ 0xD1FF_5EED_0BAD_C0DE);
        let stmts = rng.random_range(20..60) as i32;
        let mut g = prof.generator(seed, stmts, true);
        let tail = g.rand_tail();
        let pid = format!("COBRAND-{:08}-{}", seed, tail);
        let text = g.generate(&pid, &format!("crustsmith seed={} fuzz-aquarium common profile", seed));
        if let Some(e) = check_program(&text) {
            eprintln!("seed {}: structural check failed, left out: {}", seed, e);
            continue;
        }
        std::fs::write(out.join(format!("{}.cbl", seed)), text).expect("write program");
        written += 1;
    }
    eprintln!("{} programs in {}", written, out.display());
}
