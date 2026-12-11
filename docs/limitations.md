# Limitations

A generated checker runs and compiles, including its soundness scaffold. Its
soundness still depends on proofs the calculus author must provide.

## Open proof obligations

CPC invariant seeding is enabled by default. The state machine, invariants,
rule bridges and checker soundness proof start from Logos, but each generated
rule begins with `sorry`. `Proofs/Semantics.lean` also leaves the translation
and Boolean evaluation bridges open; `Proofs/StabilitySupport.lean` leaves
closed-formula stability open. Other requested front-end theorems can carry
additional obligations. Hygiene checks report all remaining work.

`--no-cpc-invariants` retains custom-contract stubs: invariant placeholders must
be replaced and rule obligations defined before soundness can be developed.

## A fixed proof format and semantic target

The front end reads Ethos s-expressions for a Eunoia calculus. The parser is
unverified, and the theorem concerns the assumptions as parsed, without checking
an original SMT problem. The default contracts use SMT-LIB model semantics and
require `and` to translate to conjunction. A different target may require
changes to the seeded proofs as well as to the semantics files.

Generic translation checks require every argument to translate. CPC uses more
specific argument masks for some rules; a new calculus must strengthen its
`TranslationChecks.lean` when a rule proof requires it. Seeding invariants does
not infer those per-rule requirements or copy CPC's completed rule proofs.

## Dependencies and compiler updates

The runtime builds without Mathlib. Verification needs the Mathlib revision
pinned in `verification/lakefile.toml`; use `scripts/setup.sh --proofs` to fetch
its sources and required caches. Changing the Lean toolchain also requires a
compatible Mathlib revision.

The compiler and semantics are pinned, and updating either can invalidate proof
statements. The current reference is Logos `c88e4c2d` with Ethos `e13c7a42`
and Lean 4.36.0. `new_checker/defs/smt.eos` and the type-default proofs are
from Logos #566, which that Ethos commit needs and which was not yet merged on
2026-12-10. The installer checks the complete generated module set before
copying files. It also removes redundant dispatcher wildcards when every enum
constructor has an explicit branch, so all dispatcher modules are compiled in CI,
and the empty `mutual` block that the compiler writes for a calculus without
datatypes, which Lean does not parse.

A checker generated with `--no-datatypes` refuses every proof that uses a
datatype, with an `unknown identifier` error. Changing that answer later is an
edit to the semantics plus three proof files; `install/defs/profile.conf` says
which. The model now varies more from one calculus to the next, so a Logos
proof about SMT-LIB that names a theory may not apply to a calculus without it.

`--no-parser` now survives installation. Such a project has a parser stub that
returns a clear error, so text-proof regression tests do not apply until the
parser is installed with `--parser`.

The generator suite compiles the small examples and installs CPC and CPCMini.
None of those examples has arithmetic, arrays, bit-vectors, sequences or sets,
so the type-default proofs for those theories are compiled for CPC, with
datatypes. A calculus that has one of them and excludes datatypes is not
covered by CI.
It does not compile all CPC rule proofs or validate arbitrary replacement
SMT semantics.
