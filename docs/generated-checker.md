# Anatomy of a generated checker

What `new_checker/new-checker.sh` produces, how to find your way around it, and
which option decided each part.

This describes the **generated project**, not this repository. For this
repository — the templates and the generator — see the *This repository*
section of the [README](../README.md).

A generated checker is **structurally** standalone: it owns the compiler that
regenerates it, builds without anything from here, and can be moved anywhere or
made a repository of its own. What it does keep is a link back to this
documentation — this page, the [Logos experience
report](logos-experience-report.md) and [Limitations](limitations.md) — because
those describe checkers of this shape in general and go on changing. A copy
shipped into the project would be stale the day it was written.

So: what is specific to a calculus lives in that project, in its `README.md`,
`docs/development.md`, `docs/calculus.md` and `install/README.md`. What is
general lives here.

Throughout, `<Checker>`, `<Calculus>` and `<Format>` stand for what was passed
to `--checker`, `--calculus` and `--format-name`.

---

## Where to start reading

In this order, when you open a checker you did not generate:

1. **`README.md`** — what it is and how to build it.
2. **`docs/calculus.md`** — what calculus it checks, what the signature must
   provide, and its profile.
3. **[The Logos experience report](logos-experience-report.md)** — every `sorry`
   the checker contains, in reading order, with what the same obligation cost
   Logos. It lives here rather than in the generated project, since it describes
   Logos rather than any one calculus.
4. **`install/README.md`** — how it is regenerated from the signature, and
   crucially *what regeneration overwrites and what it preserves*.
5. **`docs/development.md`** — the working loop: build, check, add a rule.
6. **`<Calculus>/`** — the package itself. Every module says in its own header
   whether it is generated or hand-written.

If you only want to know how far the work has got, two commands answer it:

```bash
scripts/rule-status.sh      # how many rules are proven
scripts/run-ci.sh hygiene   # what is still `sorry`
```

## The tree

```text
<Checker>/
  README.md                  what this checker is
  AGENTS.md                  instructions for a coding agent working here, with a
                             one-line import under the name one assistant reads
  lakefile.toml              the Lake package
  lean-toolchain             the pinned Lean version
  Main.lean                  the executable: read a proof, print a verdict

  <Format>.lean              reading the input proof format --
  <Format>/Sexp.lean           an s-expression reader and a table-driven
  <Format>/Parser.lean         parser. Independent of the calculus.

  <Calculus>.lean            the calculus library root
  <Calculus>/                the calculus and its proof modules
    Proofs/Rules/            one file per rule of the signature
    Proofs/RuleSupport/      what every rule statement is written against

  install/                   regenerating the calculus from its signature
    defs/<Calculus>.eo         the Eunoia signature
    defs/<Calculus>.eos        what its symbols mean
    defs/smt.eos               the SMT-LIB semantics that is written against
    defs/profile.conf          the calculus profile
    get-eo-compiler.sh         fetch and build ethos-eoc, and ethos
    install-<calculus>.sh      compile the signature into <Calculus>/
    deps/                      the Ethos tree and the compilers (gitignored)
    README.md

  verification/              semantic models and proofs, with Mathlib
  scripts/                   setup.sh, build.sh, build-rules.sh, rule-status.sh,
                             check-proof-hygiene.sh, check-with-ethos.sh,
                             run-ci.sh
  docs/                      calculus.md, development.md
  test/regress/              proofs, expected verdicts, and a runner
  .github/workflows/ci.yml
  .gitignore
```

## Invariants, proofs, and the runtime boundary

`--cpc-invariants` is enabled by default (`CPC_INVARIANTS="yes"` in config).
It seeds `Proofs/CheckerState.lean`, `CheckerCore.lean`, `Checker.lean`,
`RuleSupport/Contract.lean`, and `Invariants/Stability.lean` from Logos.
`RuleSupport/Support.lean` imports the contract and remains the place for
calculus-specific rule support. `Invariants/Extra.lean` re-exports stability.
The mini package receives the same seed under its own module name.

The seeded invariants have content: stored terms have Boolean types and SMT
translations, derived terms carry contextual truth, and assumptions are stable
under variable-model changes. Rules prove `StepRuleProperties` or
`StepPopRuleProperties`; these obligations are usable from the first rule.

`--no-cpc-invariants` instead generates the original custom-contract stubs.
Its invariants are placeholders, and its obligations are empty propositions
that cannot be accidentally proved by `trivial`.

Signature installation overwrites generated modules and the rule dispatcher,
creates absent rule files, and preserves all hand-written proof files. The
invariant option selects initial contents; it is not an installer switch.

The executable's Lake project depends only on the parser and static compiler
modules. `verification/lakefile.toml` adds pinned Mathlib for `SmtReal`, model
semantics and proofs. `scripts/build.sh` routes semantic/proof module targets
there automatically. `scripts/setup.sh` performs compiler installation,
signature installation and the executable build; `--proofs` also prepares the
verification dependencies and builds `ApiCorrect`.

A fresh checker still has rule proof obligations and open semantic bridges:
`Proofs/Semantics.lean` relates EO typing to SMT Boolean typing and establishes
Boolean model evaluation; `Proofs/StabilitySupport.lean` relates closedness to
variable-model stability. The seeded checker proof depends on these. Other
requested front-end theorems can also contain `sorry`. Compilation alone does
not establish soundness.

## Which option produced what

| option | what it decides |
| ------ | --------------- |
| `--checker NAME` | the project directory, the Lake package, the executable (lowercased), and `<Calculus>/<Checker>.lean` + `<Checker>Term.lean` |
| `--calculus NAME` | the calculus library: `<Calculus>.lean` and `<Calculus>/` |
| `--format-name NAME` | the format library: `<Format>.lean`, `<Format>/Sexp.lean`, `<Format>/Parser.lean`. Defaults to `Eunoia` |
| `--toolchain VERSION` | Sets both `lean-toolchain` and `verification/lean-toolchain`. If you change the Lean release, select a matching Mathlib revision in `verification/lakefile.toml`. |
| `--out DIR` | where the project is written, as `DIR/<Checker>`. Defaults to `new_checker/checkers/` in this repository, which is not kept in git |
| `--into DIR` | write the project into `DIR` itself: an existing directory holding nothing but `.git` and a licence, such as a repository just created for it. Nothing in it is deleted. Not with `--out`, `--force` or `--clobber` |
| `--signature` / `--semantics` / `--smt-semantics` | `install/defs/*` |
| `--spec DIR` | all three of the above at once (`smt.eos` only when it differs from the default, `new_checker/defs/smt.eos`), plus `test/` → `test/regress/`, `mini-rules` → `MINI_RULES`, and `profile` → `install/defs/profile.conf` |
| `--dummy-rule` | with no signature given, a **working** starter instead of commented stubs: a one-rule signature, its semantics, and five regression proofs covering every verdict |
| `--[no-]cpc-invariants` | seed CPC invariants, rule contract and checker proofs (default: enabled) |
| `--mini` | `<Calculus>Mini.lean`, `<Calculus>Mini/`, and a second `lean_lib`. For a calculus large enough to have a build-time problem; see below |
| `--mini-rules "A B"` | which rules that package keeps (`MINI_RULES` in the install script) |
| `--hygiene-ci` | whether `hygiene` is among the default groups of `scripts/run-ci.sh` |
| `--theorems LIST` | optional front-end statements: `all`, `none`, or a subset of `translation`, `nonvacuity`, `canonicity`, `modelwf`. The checker seed and its semantic dependencies are always generated. |
| `--force` / `--clobber` | regenerating over an existing project. `--force` refuses if it holds rule proofs or a git repository; `--clobber` deletes it regardless, and is not recoverable |
| `--no-datatypes` | no algebraic datatypes in the checker: adds `(define-feature datatypes :exclude)` to `install/defs/<Calculus>.eos` unless it is there, drops `:keep` from the datatype entries of the project's `smt.eos`, and selects the datatype-free text of `Proofs/{StaticTyping,TypeDefaultArms,TypeDefaults}.lean`. Implied by a semantics that already excludes them |
| profile flags (`--[no-]scopes`, `--[no-]list-premises`, `--[no-]datatypes`, `--[no-]binders`, `--[no-]value-ordering`, `--indexed-ops N`, `--[no-]parser`) | `install/defs/profile.conf`, which the installer re-checks against the compiled signature |

Two things are decided *after* generation, by the install script rather than by
the generator:

- **`install/install-<calculus>.sh --mini`** is what actually compiles the
  reduced package. `--mini` at generation time creates it; this fills it in.
- **`install/get-eo-compiler.sh`** carries `ETHOS_VERSION` and `DEV_MODE=0` —
  which commit of the Eunoia compiler gets built. Constants in that script, not
  generator options. `--tip` overrides for one run. Note that the commit and
  `install/defs/smt.eos` are pinned *together*; see `install/README.md`.

### `--mini` is for CPC-sized calculi

**`--mini`** generates a second package: the same signature compiled with a
handful of rules and no parser, refreshed by `install/install-<calc>.sh --mini`.
Which rules it keeps comes from `--mini-rules`, or from a `mini-rules` file in
the specification directory — `new_checker/examples/cpc` is the only one here that has one.

It answers a build-time problem, so it is worth having only for a calculus that
has one. On the CPC example the reduced package builds in **8 seconds against
83**, from 2,130 lines against 20,350, and a proof about the checker does not
depend on how many rules the calculus has, so it can be developed there and
moved across. On a calculus that already builds in seconds it buys nothing and
costs a second package to keep in step, which is why it is off by default and
why the small examples do not use it.

### `--hygiene-ci`

**`--hygiene-ci`** decides whether `scripts/check-proof-hygiene.sh` runs in CI
from the first commit. It greps for `sorry`, `admit` and `axiom`, builds
nothing, and exists to stop an unproven rule landing silently — which matters
because CI cannot afford to build every proof. Off by default: a checker
scaffolded from a large signature starts with one `sorry` per rule and would be
red from the start. Turn it on for a small calculus proved as it grows, or once
the stubs are discharged.

## Where a checker lives

`--out` decides. The default is `new_checker/checkers/` inside the Eudaimonia repository,
which is **not kept in git**: everything a run writes there is reproducible from
`new_checker/config.sh` and `new_checker/templates/`, so trying the generator out leaves nothing behind.

A checker you intend to develop belongs somewhere else. It will accumulate
hand-written Lean — the per-rule proofs live inside the generated package — and
that wants a repository of its own:

If that repository already exists — just created, holding only `.git` and
perhaps a licence — fill it with `--into`:

```bash
new_checker/new-checker.sh --checker Demo --calculus Lra --dummy-rule --into ~/demo
```

`--into` names the project directory itself, not its parent, and deletes
nothing. It refuses a directory holding anything else and names what it found,
so a `README.md` or `.gitignore` made with the repository has to be removed
first; the run writes its own. Otherwise `--out` makes a new directory under the
one it is given:

```bash
new_checker/new-checker.sh --checker Demo --out ~/src     # writes ~/src/Demo
```

It builds without anything from the generator, so it can equally be generated in
place and moved afterwards.

### Regenerating over an existing checker

Regeneration writes the *scaffolding* again, and that is all it is meant to
replace. It cannot put back what someone has written, so it refuses rather than
risking it:

| | |
| --- | --- |
| no flag | refuses if the directory exists at all |
| `--force` | regenerates, but **still refuses** if the directory holds rule proofs under `<Calculus>/Proofs/Rules/` or a `.git` — and says which |
| `--clobber` | deletes the directory regardless. Not recoverable |

To refresh the *calculus* of a checker that has been worked in — which keeps
every proof — use that checker's own installer rather than the generator:

```bash
cd <checker> && install/install-<calculus>.sh
```

## Remaining work

Rule soundness and calculus-specific semantic bridges remain the author's work.
See [Limitations](limitations.md) for the current boundary and
[TODO.md](../TODO.md) for the historical roadmap.
