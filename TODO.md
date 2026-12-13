# Roadmap

> Current baseline (2026-12-10): generated checkers now use Logos `c88e4c2d`
> (with the SMT-LIB semantics of Logos #566), Ethos `e13c7a42` (on Ethos
> `main`) and Lean 4.36.0, split runtime from verification, and seed
> CPC checker invariants by default. The historical measurements and requests
> below predate that update. See the [current limitations](docs/limitations.md)
> for remaining obligations.


What [Logos](https://github.com/cvc5/logos) has that a generated checker will
need. Each item names the Logos files it corresponds to, so that what is being
generalized is always in view.

The generator currently produces the *shape* of all of this — every module
below exists as a stub carrying its own description — and none of the content.
The ordering is roughly the order in which the items unblock each other.

---

## 1. Compiling the signature

The whole point, and the thing everything else waits on. A generated project
has a `signature/` directory and no way to turn it into Lean.

- [x] **Fetch and pin the Eunoia compiler.** `scripts/get-eo-compiler.sh`.
      `ethos-eoc` is built from the `plugins/` project of an
      [Ethos](https://github.com/cvc5/ethos) checkout and reads its templates
      out of that tree, so the tree is the dependency, not just the binary.
      Builds from `ethosEoc3`, where the compiler is developed; paths recorded
      in `deps/eoc-env.sh`. Either a fixed commit or the branch head, per
      `DEV_MODE` — see the next item. Whichever it gets, it checks the fetched
      tree for `--calc-name`, `--smt-semantics`, `--semantics` and
      `--no-parser` before building, so a commit without them fails there
      rather than inside a later compile.
- [x] **Leave development mode** — done, 2026-08-30. `DEV_MODE=0`, and
      `ETHOS_VERSION` is `3cf1c03f`, the head of `ethosEoc3` on that date.
      Builds are reproducible again: two runs a month apart build the same
      compiler, and a generated checker can be regenerated identically.

      Bumping the pin turned out not to be a one-line change, which is why
      `scripts/bump-eoc.sh` exists. `install/defs/smt.eos` is a snapshot of the
      pinned commit's `tools/eoc/semantics/smt.eos`, handed back with
      `--smt-semantics`, and the semantics format is still moving — the old
      1,837-line snapshot did not parse against the new compiler at all
      (`define-value is not a form of a configuration set`). Commit and snapshot
      have to advance together, along with the digest the profile reports
      `logos-smt` from. The script does all of it; `--dry-run` reports.

      Modelled on `scripts/bump-eoc-version.py` in Logos, which pins `Cpc.eos`
      only — Logos ships no `smt.eos` and tracks the compiler's own.

- [x] **Move the pin to `main`** — done, 2026-09-16. `ETHOS_VERSION` is
      `8dc85c4d`, the 0.2.4 release, and `ETHOS_BRANCH` is `main`. The blocker
      this item named is gone: `--calc-name` and `--smt-semantics` are argparse
      options of main's `driver.py`, alongside `--semantics` and `--no-parser`.

      The bump itself was one line, because `smt.eos` did not change between
      the old pin (`406b5499`) and the release, so the snapshot half of the pin
      was already current — `bump-eoc.sh` reported every `examples/*/smt.eos`,
      `Cpc.eos` and the digest unchanged. What was not one line is that the
      branch is named in prose in five places, and that `--tip` resolves
      `ETHOS_BRANCH`: moving it would have silently redirected the weekly
      drift job at `main`, where a format change appears only after it has
      shipped. `get-eo-compiler.sh` grew a `--branch` flag and
      `smt-drift.yml` now names `ethosEoc3` explicitly.

      A generated checker now pins a *released* commit, which is what
      [docs/eoc-requests.md](docs/eoc-requests.md) item 2 asked for and what
      the reproducible-build claim in the README rests on.
- [x] **Take ethos #325** — done, 2026-12-10. `ETHOS_VERSION` is `e13c7a42`.
      The compiler now emits theories by need and can leave datatypes out. The
      pin could not move alone: #325 removed names that the `smt.eos` of Logos
      `c88e4c2d` uses, so the snapshot and the type-default proofs come from
      Logos #566 at `d94e2fd4`. CPC's generated Lean is byte-identical across
      the move. `smt-drift.yml` now watches `main`, since `ethosEoc3` stopped
      moving on 2026-11-21.
- [x] **Re-check the snapshots against merged Logos #566.** On 2026-12-13
      `new_checker/defs/smt.eos` matched the merged file at Logos `03240ccd`
      byte for byte. The upstream source files for the three adapted proof
      templates have the same Git blobs at the pull request head and merge
      commit. See [snapshot provenance](new_checker/examples/cpc/README.md#provenance).
- [x] **Run the compiler and install what it publishes.**
      `install/install-<calc>.sh` in a generated checker drives
      `driver.py lean` with `--semantics`, `--smt-semantics` and `--calc-name`,
      then installs the published tree. Verified against `new_checker/examples/cpc`: 8
      signature-wide modules and 591 rule files, byte-identical to what Logos
      carries modulo the generated header, and the result builds.
- [x] **Preserve per-rule proofs across a regeneration.** Signature-wide
      modules are overwritten; files under `Proofs/Rules/` are kept, because the
      proof lives in the same file as the generated statement. Verified: a
      second install reports `0 written, 591 preserved` and a hand edit to a
      rule file survives it.
- [x] **`--check` mode.** Installs into a throwaway copy and compares, exiting
      1 if anything would change. Doing the real install and comparing is what
      keeps the check from drifting from the install it checks.
- [x] **The checker owns its own development infrastructure.** A generated
      directory has `install/` (compiler setup, installer, `defs/`), `scripts/`
      (build, proof hygiene, CI groups), `docs/` about its own calculus,
      `test/regress/`, a CI workflow and a `.gitignore` — the Logos shape. It
      does not refer back to this repository.
- [x] **`--force` no longer destroys proofs.** `new_checker/new-checker.sh --force`
      refuses when the target holds rule proofs or a git repository, names what
      it found, and points at the checker's own installer — which is the right
      way to refresh a calculus, since it keeps every proof. `--clobber` is the
      explicit, unrecoverable "start over anyway".
- [x] **Cache the signature.** A signature given by path is recorded into
      `install/defs/<Calculus>.eo` as one self-contained file: every
      `(include "...")` replaced by the text of the file it names, each file
      once and in the order ethos reads them, comments dropped. So a checker
      carries the signature it was built from and a regeneration needs nothing
      outside it, and a diff of that file is a diff of the calculus.
      `--no-record` skips it, and a `--rules` run records nothing since a
      reduced calculus is not the signature.

      Verified against cvc5's `proofs/eo/cpc/Cpc.eo` — a tree of 14 includes.
      The flattened result compiles to Lean identical to compiling the original
      tree, which is the property that makes the copy worth keeping.

## 2. Reading proofs

- [x] **A signature-independent parser library.** A generated checker carries
      `Eunoia/` — an s-expression reader and a table-driven parser for the
      Eunoia proof format, adapted from Logos\'s `Logos/Sexp.lean` and
      `Logos/Parser.lean`, ~1,080 lines. Named for the format rather than for a
      checker, since the checker\'s own name is the user\'s to choose. The
      installer rewrites the compiler\'s `Logos.Parser`/`Logos.Sexp` imports
      onto it.
- [x] **Delivery decided: vendored.** A generated project stays self-contained
      and movable, which is worth more here than letting fixes propagate from a
      shared dependency. Revisit if several checkers ever exist at once.
- [x] **The parser is wired to the correctness statement.** `Api.lean` is one
      function from file text to verdict; `ApiChecks.lean` proves each check is
      the component of `correct___eo_is_refutation` it stands for — including
      that the constant-stack fold over the parser\'s list is the same run as
      the recursion over the `CArgList` — and `ApiCorrect.lean` states
      soundness about the text of a file, deriving it from the one theorem the
      user fills in. All of it proven except that theorem.

## 3. The correctness development — **the user's, not the framework's**

This section used to list the proofs as roadmap items. They are not: they are
what someone writing a checker owes for *their* calculus, and no amount of
framework work discharges them.

What the framework can do here, it has done — the obligations now arrive as
named, individually-buildable stubs rather than as absence:

- [x] **Stated as front-end theorems.** `ModelWf.lean` plus
      `Proofs/{TypePreservation, TranslationTypePreservation, NonVacuity,
      Canonicity}.lean`, each a leaf so a `sorry` in one does not block the
      others.
- [x] **Sized honestly.** [docs/logos-experience-report.md](docs/logos-experience-report.md)
      reports what each obligation cost Logos, with the Cpc/CpcMini pair
      separating costs that follow the signature from costs that follow the rule
      count.
- [x] **The seam identified.** `Proofs/Invariants/Extra.lean` is what actually
      differs between two checkers; everything else in the checker layer is
      shared or should be.

Still framework work, because these should not be the user's at all:

- [ ] **`Proofs/Checker.lean` should arrive proven, not stubbed.** Byte-identical
      between Logos's two packages. Two things block it, measured from the
      transitive closure of `CpcMini/Proofs/Checker.lean` (15,868 hand-written
      lines, 25 files):

      *The semantics layer is not the problem.* It enters through one import,
      `Proofs/Common.lean`, which uses only **15 distinct names** from
      `Translation/` and `TypePreservation/` — two of them the front-end
      theorems a generated checker already declares. A seeded checker layer
      could rest on those stubs, leaving ~4,988 lines of real checker layer.

      *The rule set is.* `RuleLemmas.lean` imports **all 591 rule modules**, and
      `Checker.lean` imports `RuleLemmas` — so it cannot build until every rule
      proof compiles, which in a fresh checker is never.

      **The fix:** `Checker.lean` uses two theorems from `RuleLemmas`, in four
      places. Take them as hypotheses instead. It then builds standalone and
      proven, and the rule set is applied where it is known. See
      [docs/eoc-requests.md](docs/eoc-requests.md) item 5.

      **Re-measured 2026-09-17**, and the four-place figure is right about the
      edit and wrong about the change. The file is 901 lines, not 1,063; the
      two theorems are the only thing it takes from `RuleLemmas`; but 15 of its
      25 declarations need them transitively, and one of those is
      `correct___eo_is_refutation`, which the whole public API names. So the
      soundness statement becomes conditional on the rule bridge — the right
      shape, and a change to somebody else's public theorem rather than a local
      one. Numbers and the affected/unaffected split are in item 5.

      Carried to logos as [`docs/discussion.md`](docs/discussion.md) `D12`.
      Logos's own `scripts/check-checker-soundness.sh` already typechecks
      `Checker.lean` and `ApiCorrect.lean` with both bridge theorems stubbed by
      `sorry`, in about a second, and passes — so the premise is demonstrated
      in their tree, and the topic asks them to make the module structure match
      what the script simulates.
- [ ] **`Proofs/CheckerCore.lean` likewise, probably.** Its differences from
      `CpcMini`'s are simp-lemma lists and one namespace qualifier.
- [x] **`Proofs/RuleSupport/Support.lean` needs at least a shape** — done.
      It now defines the seven names every rule statement is written against,
      plus the helper the unprovable obligation is built from,
      so **rule files compile in every calculus** (verified on CPC's 591, plus
      a 3-rule and a 1-rule signature). The split is deliberate: hypotheses are
      defined for real, so no rule statement is vacuous; the two obligations are
      an empty `Prop`, so a rule can only be closed with `sorry` and the stub
      cannot be mistaken for a satisfied contract.

      Measured while doing it: the seam is **calculus-independent**. Across 595
      generated rule files the statements collapse to two shapes — `step` and
      `step_pop` — identical apart from the rule's own name. That is an argument
      for eoc seeding it; see `docs/eoc-requests.md` item 5.

- [x] **`Proofs/CheckerCore.lean` supplies what `RuleLemmas.lean` needs** —
      done, 2026-08-30. The dispatcher is generated *with its proof bodies*,
      against a checker layer nothing defined: four state invariants,
      `CmdStepFacts`, `stateStepPopSuffix` and ten bridge lemmas. The template
      now stubs all sixteen, on the same discipline as `Support.lean` —
      invariants are `True` so the dispatcher's hypotheses stay satisfiable,
      `CmdStepFacts` is an empty `Prop` so nothing closes it by accident.

      Two structural findings on the way. The template had `Support.lean`
      importing `CheckerCore`, which is **backwards** — in Logos the chain runs
      `CheckerCore -> CheckerState -> Contract -> Assumptions`, and the seam has
      to be *below* the checker layer, not above it. Fixed. And the interface is
      fixed by the compiler rather than by the calculus: 16 names, of which a
      calculus without `step_pop` rules needs a subset.

      Verified on `Scoped`: the dispatcher, `Proofs/Checker.lean` and
      `ApiCorrect` all build. The framework CI builds them every run, so the
      layer cannot silently rot.

- [ ] **Drop the `RuleLemmas.lean` exclusion once eoc stops emitting a needless
      wildcard.** The remaining blocker is not the checker layer but a codegen
      detail: the dispatcher's `cases` over the rule enum always closes with
      `| _ =>`, and Lean errors with `Wildcard alternative is not needed` when
      the rules are all plain `step` rules and the enum is already exhausted.
      No `set_option` suppresses it. Filed as
      [item 4b](docs/eoc-requests.md), now the top priority there.

## 4. From the theorem to the executable — **done**

The part that makes the printed verdict mean the theorem rather than an
informal argument about it. All of it is now generated, working, and in the
**F** category — copied in complete rather than left for the user.

- [x] **One function for what the executable does.** `Api.lean`:
      `check_proof : String -> Except String Verdict` — parse, then the three
      checks standing for the theorem's hypotheses.
- [x] **Proofs that each check is the component it stands for.** `ApiChecks.lean`,
      eight theorems, **no `sorry`** — including that the constant-stack fold
      over the parser's list is the same run as the recursion over the
      `CArgList`, which is what licenses the efficient implementation.
- [x] **The theorem restated about file text.** `ApiCorrect.lean`:
      `correct___check_proof`, derived from `Proofs/Checker.lean`.
- [x] **Three verdicts, not two.** `correct` / `incorrect` / `incomplete`, all
      three reachable for the right reasons, with a regression proof each.
- [x] **Diagnostics.** Both rejections are localized: `incorrect` replays the
      proof and names the command that got stuck, `incomplete` names what the
      semantics does not model.

## 4b. Modularizing Logos — what is actually reusable

Notes from measuring the Logos tree, for whoever works on making a second
checker cheap. **`Cpc/Proofs/` is 97.7% of the package** (734,867 of 751,808
lines, 816 files), so this is where the question lives.

### The prerequisite: a stable core model

The obvious approach — grep for signature vocabulary, call the files that
mention none of it reusable — **does not work**, and it is worth writing down
why, because the metric is seductive.

Compilation *configures the model*. Diffing the `CpcMini` package against `Cpc`,
both compiled from the same signature, one with five rules:

| generated module | CpcMini | Cpc |
| ---------------- | ------- | --- |
| `SmtModel.lean` | 743 | 2,186 |
| `Spec.lean` | 105 | 475 |
| `SmtModelDefs.lean` | 171 | 297 |
| `LogosTerm.lean` | 135 | 312 |
| `SmtEval.lean` | 74 | 175 |
| `SmtValueOrder.lean` | 156 | 156 (identical) |

So a proof file that never names an operator is still *stated about* a
`SmtModel` that varies with the signature. Syntactic independence is not
semantic independence, and only `SmtValueOrder` is invariant outright.

- [ ] **Stabilize the SMT-LIB model as a fixed base that signatures extend**,
      rather than a per-signature emission. This is the prerequisite for
      everything below it: until the model is fixed, a "generic" proof about it
      is generic only by coincidence.

### What that would unlock

Measured the same way — diffing `CpcMini` against `Cpc` — parts of the
hand-written proof tree are already invariant, and parts are not:

| file | CpcMini | Cpc | differing lines |
| ---- | ------- | --- | --------------- |
| `Canonical/TypeDefaultBasic.lean` | 228 | 228 | **0** |
| `TypePreservation/Datatypes.lean` | 1,334 | 1,334 | **0** |
| `TypePreservation/Common.lean` | 529 | 529 | 4 |
| `TypePreservation/Nonvacuity.lean` | 104 | 104 | 2 |
| `TypePreservation/Model.lean` | 203 | 208 | 15 |
| `Invariants/Stability.lean` | 488 | 550 | 108 |
| `TypePreservation/Base.lean` | 411 | 832 | 521 |
| `TypePreservation/Support.lean` | 95 | 957 | 862 |
| `TypePreservation/CoreArith.lean` | 255 | 1,203 | 1,092 |
| `Translation/Apply.lean` | 120 | 17,003 | 17,033 |

`TypePreservation/` is roughly half invariant and half configured;
`Translation/` is thoroughly per-calculus. The two packages also maintain these
by hand in parallel, so some of the difference is duplication rather than
necessity — worth separating before drawing conclusions from any single row.

- [ ] **Extract the invariant core** once the model is stable. The core checker
      proof (`Checker.lean`, `CheckerCore.lean`, `CheckerState.lean`,
      `Invariants/`, `Common.lean` — about 4,900 lines) depends on the signature
      through exactly **two** operators, `and` and `imp`. It was four; Logos
      has since removed the dependence on `eq` and `not`, which is evidence
      that the remaining two are close to irreducible — they are what the
      *statement* of soundness needs, not what any rule needs. `Checker.lean`
      alone references **no** `UserOp` and **no** `CRule`.
- [ ] **Add a third file category to this template: L, library.** It currently
      splits files into G (generated, overwritten) and H (hand-written,
      preserved). What the above produces is neither: files a generated project
      *inherits* rather than writes. That distinction is the difference between
      a scaffold and a framework.

### What makes it tractable, and what to watch

`Term` has **no per-operator constructors**. Operators live in the
`UserOp`/`UserOp1`/`UserOp2`/`UserOp3` enums and `Term` is uniform (`UOp`,
`Apply`, plus core), so the core proofs never pattern-match an individual
operator. Parameterizing `Term` over the op enums with a small class supplying
the four required operators is therefore far cheaper than abstracting the term
algebra.

The risk to price first: the proofs lean on `simp` over concrete constructors,
and abstraction routinely breaks that automation. Try it on
`Invariants/Stability.lean` — 319 lines, one operator — before committing the
other 4,600.

### Corrections from the Logos maintainer

Logos's [`docs/modularity.md`](https://github.com/cvc5/logos/blob/main/docs/modularity.md) (2026-08-29) measures the same tree from the other
side and sends back two corrections to what is above. Both are accepted, and
both were verified here rather than taken on trust.

**The required-operator list was stale, twice.** It is now **`and` alone**.
`not` and `=` went, then `imp` — the last by accident, five `eo_interprets_imp_*`
lemmas in `CheckerState.lean` that nothing in the checker used. Verified: the
core files name `UserOp.and` and nothing else, and `Proofs/Checker.lean` names
no `UserOp` at all.

The *reach* of that one operator has since narrowed as well: it is no longer on
the path a proof takes through the checker, only in the statement of what a run
proves. See item 1c of [docs/eoc-requests.md](docs/eoc-requests.md).

**The 108 differing lines in `Invariants/Stability.lean` are necessity, not
duplication.** Cpc carries the real `StableWhenTrueInAnyVarModel` machinery;
CpcMini defines it `True`. The table above should not be read as saying that
file has drifted.

### What the report establishes that this roadmap could not

Measuring from outside, the best available evidence was a diff between two
packages. From inside, the maintainer can say what the diff *means*:

- **`Proofs/Checker.lean` is byte-identical between `Cpc` and `CpcMini`**
  modulo the package name — verified here. Zero `CRule`, zero `UserOp`, three
  `Term` constructors. And the two packages differ in rule set (591 vs 5), in
  signature, *and* in which invariants their rules need, so this is real
  separation rather than two calculi that happen to be similar.
- **`CheckerState.lean` contains no occurrence of `Invariant`** — verified.
- **The extra-invariant slot** (`Invariants/Stability.lean`) is the designed
  escape hatch: four `abbrev`s plus a preservation lemma, pointed at `True` by a
  calculus that needs nothing. It is coupled to `RuleSupport/Contract.lean`, and
  the report is explicit that the two choices are made together, up front.
- **The layering is the reusable unit, and it is template reuse, not library
  reuse.** The report accepts the finding above that compilation configures the
  model, and agrees the same text about two different types is what
  byte-identity buys — so stabilizing the SMT-LIB model comes first.

- [x] **Seeded `Proofs/Assumptions.lean` from CpcMini's generic version.** It
      is now real rather than a stub: a term is translatable when the semantics
      gives it a type, a command when its arguments do. Nothing in it names a
      rule or an operator, which is why it works for any signature. `Decidable`
      instances added so `Api.lean` can keep deciding them, and both bridge
      lemmas in `ApiChecks.lean` are proven against the real predicates.

      Consequence worth knowing: the verdicts became accurate, so the
      HelloWorld proof now returns `correct` rather than `incomplete`. A
      separate regression proof covers `incomplete` genuinely — a sort
      constructor applied to a sort, which the formalization has no counterpart
      for, the same case Logos uses.
- [ ] **Adopt the generated `CmdTranslation.lean`.** ethos-eoc emits it as of
      the 2026-12-06 baseline and the installer installs it, but
      `TranslationChecks.lean` still states generic conditions. Logos
      `c88e4c2d` builds `cmdTranslationOk` from it; doing the same here means
      changing `TranslationChecks`, its `Decidable` instances in `ApiChecks`,
      and the two `push_assume` steps of the seeded `Proofs/Checker.lean`
      (Logos #542). It supersedes the item below.
- [ ] **Strengthen `cmdTranslationOk` per rule as proofs are written.** Cpc's
      257-line version names 32 rules because some need more than "the
      arguments translate", and which kind a rule needs is discovered while
      proving it. Logos's roadmap (TODO 1 there) wants that table generated from
      the rule files rather than hand-maintained; worth tracking, since it is
      the only hand-written non-rule file in Logos that mentions a rule.
- [ ] **Track the checker layer as it becomes seedable.** The report\'s TODO 2
      proposes promoting `Checker.lean`, `CheckerState.lean`,
      `RuleSupport/Contract.lean` and a generic `Assumptions.lean` to eoc
      templates, installed once and preserved thereafter — the treatment
      `Proofs/Rules/*.lean` already gets. That is precisely the **L (library)**
      category this template lacks, arriving by the cheaper route. When it
      lands, those four stop being stubs a user writes and become files a
      generated checker inherits.
- [ ] **Take the report\'s advice to start from `CpcMini`.** The worked example
      here is `new_checker/examples/cpc`, which generates 591 rule stubs and a full
      semantics layer. A minimal specification would exercise the same pipeline
      in seconds. This is the same item as the mini calculus in §6, now with an
      argument for it from the other side.

### What not to chase

`Spec.lean` (180 distinct `UserOp`), `TermCompat.lean` (189), `Translation/`
(179), `Closed/` (174), `Assumptions.lean` (32 rules), the 591-way dispatch in
`Logos.lean`, and `Rules/` itself. These are per-calculus because the calculus
is what they are about.

And keep the economics in view: `Rules/` (279,000 lines, 591 files) plus
`RuleSupport/` (352,727 lines) is **84% of the tree**. Modularizing the core
buys architecture, not volume — it makes a second checker *conceivable*, not
*affordable*. The only lever on the 84% is making the operator vocabulary
itself shared, so that a calculus over the same theories inherits their support
libraries. `RuleSupport/` is already organized by theory, which is the right
axis; that is a much deeper change than the above and should be decided
deliberately rather than drifted into.

### Validating a signature

- [x] **Check the signature contract.** `install/install-<calc>.sh` checks all
      four requirements against the compiler's output *before* installing
      anything, and refuses naming what is missing: that `and` exists, that it
      is `:right-assoc-nil true` (evidenced by the `__eo_nil` arm the attribute
      generates), and that the semantics sends it to `SmtTerm.and`. The checks
      are on the compiler's output rather than the signature text because the
      name an operator compiles to need not be its spelling, and the attribute
      is only visible in what it generates.

      This implements TODO 8 of Logos's [`docs/modularity.md`](https://github.com/cvc5/logos/blob/main/docs/modularity.md), and refines it.
      The report lists `:right-assoc-nil true` as a flat requirement; measuring
      it showed the restriction is narrower. Compiling CPC with `and` declared
      as a plain binary operator leaves the input assumption list, the
      refutation test and the SMT translation **byte-identical** — the core does
      not use the attribute at all. What changes is that the parser stops
      accepting n-ary `(and a b c)`, which is surface syntax, and that
      `__eo_nil` loses its `and` arm.

      That arm matters only where premise lists are gathered with `and`, which
      is a per-rule declaration: CPC has 11 such call sites, another calculus
      may have none. So the check is conditional — it errors only when the
      generated core calls `__eo_mk_premise_list (Term.UOp UserOp.and)` and no
      nil exists for it. A calculus with binary `and` and no `and`-gathered
      premise lists is accepted, correctly.

## 4c. The calculus profile

High-level facts about a calculus that decide what a checker needs, what it must
prove, and what it can inherit. Implemented as one uniform category: a flag on
`new_checker/new-checker.sh`, a line in the generated `install/defs/profile.conf`,
and a re-check at install time where compiled output can settle it.

- [x] **Eight questions, five verified and three declared.** scopes,
      list-premises, indexed-ops, datatypes and logos-smt are checked against
      what the compiler emitted; binders, value-ordering and parser are recorded
      on trust, because nothing in the output distinguishes the answers. The installer
      prints declared against detected and names any that disagree.
- [x] **`value-ordering` is declared, not verified — and that is a finding.**
      `SmtValueOrder.lean` is *identical* between `Cpc` and `CpcMini`, so the
      compiler emits the same ordering whatever the signature. The question is
      about the semantics you write, not about what is generated.
- [x] **Corrected: `datatypes` was a vacuous check.** It grepped for
      `DatatypeDecl`, which `plugins/lean_meta/lean_meta_checker_term.lean`
      declares unconditionally — so it could only ever answer `yes`. It became
      *declared* rather than *derived*, with the reason recorded, until ethos
      #325 made the same check mean something; it is derived again. `binders` and
      `value-ordering` are declared for the same underlying reason: the
      machinery is template-fixed in eoc.
- [x] **Datatype machinery is conditional** — done, 2026-12-10, by ethos #325.
      `new_checker/examples/hello` excludes datatypes and went from 2,893
      generated lines to 2,065. What it still carries and cannot use is mostly
      the arithmetic, bit-vector, string and list built-ins of `Logos.lean`:
      [docs/eoc-requests.md](docs/eoc-requests.md) §10, which would take it to
      1,416.
- [x] **Datatypes are a feature switch** — done, 2026-12-10. `--no-datatypes`
      writes `(define-feature datatypes :exclude)` into the project's semantics
      and selects proofs with no datatype cases; a semantics that already says
      it implies the flag. The default stays `yes`, because a proof may declare
      a datatype its signature never mentions. When the signature mentions none,
      the generator says the option exists.
- [ ] **Switch datatypes on an existing project.** Today it is an edit to the
      semantics and three proof files taken from a scratch project, as
      `install/defs/profile.conf` describes. Worth a script once somebody has
      had to do it.
- [ ] **Make `no` answers do more than document, once eoc can.**
      `binders=no` should point the extra-invariant slot at `True` (per Logos's
      `docs/modularity.md`, that is what `CpcMini` does and it costs nothing),
      and `scopes=no` should mark the step-pop preservation obligations vacuous.
      These two are template-side and do not wait on the compiler.
- [ ] **Ship what `logos-smt=yes` earns.** The digest tells a generated checker
      that its SMT-LIB semantics is Logos's, unmodified. Results Logos proves
      about SMT-LIB itself are then candidates to reuse rather than reprove —
      `TypePreservation/Datatypes.lean` and `Canonical/TypeDefaultBasic.lean`
      are byte-identical across `Cpc` and `CpcMini`, so they are the obvious
      first ones. Not shipped yet: they are stated about a `SmtModel` that
      compilation configures — more so since ethos #325, which leaves out the
      theories a calculus does not use — so whether they transfer has to be
      tested rather than assumed. Advertised in the docs meanwhile.

## 4d. Ethos as a reference checker

- [x] **Build ethos alongside the compiler.** Same source tree, its own CMake
      project. `install/get-eo-compiler.sh --no-ethos` skips it.
- [x] **Cross-check the regression proofs.**
      `scripts/check-with-ethos.sh` asks both checkers the same question, using
      ethos's `--require-proof-of-false`, and compares. Run by
      `scripts/run-ci.sh` as the `ethos` group.
- [x] **Encode the one asymmetry.** Ethos has no SMT-LIB semantics, so it cannot
      distinguish `correct` from `incomplete`. Accepting a proof the generated
      checker calls `incomplete` is agreement, not a disagreement — the script
      knows this, and a checker that reported `incorrect` there would not be
      excused.
- [x] **Notes for the eoc developer.** [docs/eoc-requests.md](docs/eoc-requests.md)
      collects what a template needs from the compiler, with the evidence for
      each: conditional feature emission, `--calc-name`/`--smt-semantics` on
      `main`, a diagnostic for a premise-list operator with no nil, generated
      `cmdTranslationOk`, seeding the checker layer, and stabilizing the
      SMT-LIB model. Keep it current as things land.
- [ ] **Use ethos on the signature itself, not only on proofs.** It parses and
      type-checks a `.eo` directly, so it could report a malformed signature
      before the compiler is even run — a faster and clearer failure than
      anything downstream.

## 4e. Two verdicts or three

A scaffolding choice, not a fact about the calculus, and a bigger fork than it
looks: it decides whether the soundness theorem has side conditions at all.

`incomplete` exists because `correct___eo_is_refutation` takes
`TranslatableAssumptionList F` and `CmdListTranslationOk pf` as hypotheses. Not
checking them at run time leaves two possibilities: claim `correct` without
establishing them, which is unsound reporting; or **have a theorem with no such
hypotheses**, which holds exactly when `__eo_to_smt` is total — every term the
calculus can express has an SMT-LIB meaning. The second is the coherent
two-verdict design.

What a two-verdict project would drop:

- `Proofs/Assumptions.lean` entirely;
- two of the three checks in `Api.lean`, and `verdict` down to two branches;
- the two side-condition bridge lemmas in `ApiChecks.lean`;
- the hypotheses of `correct___eo_is_refutation`;
- the `incomplete` half of `Diagnostics.lean`, and any regression proof whose
  expected verdict is `incomplete`.

What it keeps, and this is worth being clear about: **the replay that localizes
a failing step**. That answers "where did this proof break", which has nothing
to do with how many verdicts there are — a checker with no semantics still wants
it. Earlier drafts of this roadmap said diagnostics would go entirely; that was
wrong.

- [ ] **Implement `--verdicts 2|3`.** It is a second set of templates rather
      than a flag, since the theorem statement itself changes. Worth doing for
      calculi whose translation is total, where a permanently-unreachable
      `incomplete` is a verdict that can only mislead.

## 4f. Starting from something that works

- [x] **A starter signature.** `--dummy-rule` writes a working one-rule calculus
      instead of a commented stub — signature, semantics, and five regression
      proofs covering every verdict. Builds in ~12s and passes its own tests.
      `new_checker/examples/hello` is the same as a specification directory.
- [x] **A second calculus, which paid for itself immediately.** Compiling
      anything other than CPC exposed three bugs that CPC could not:
      the installer only worked for a checker named `Logos`; the indexed-op
      detection crashed on a calculus with no indexed operators; and its regex
      matched every line. All three were invisible while CPC was the only test.
- [x] **The open derivability questions are settled** — 2026-12-10. At
      `e13c7a42`, `Term`'s datatype constructors follow the semantics, the
      types and values of the SMT-LIB model follow the calculus, and `Term`'s
      literals (`Numeral`, `Rational`, `Binary`, `String`) and `Var` are always
      there.

## 4g. The calculus-specific seam

- [x] **`Proofs/Checker.lean` reclassified F\*.** It is not calculus-specific:
      in Logos it is byte-identical between `Cpc` (591 rules) and `CpcMini` (5),
      packages differing in rule set, signature *and* required invariants, and
      it names no rule and no `UserOp`. It carries a `sorry` here only because
      upstream maintains it per package rather than seeding it. The template now
      says so rather than presenting it as work.
- [x] **`Proofs/Invariants/Extra.lean` — the seam, ported from Logos.** The four
      slot abbrevs (`checkerExtraInvariant`, `cmdExtraOk`, `CmdListExtraOk`,
      `extraAssumptionListOk`) plus the preservation obligation, all pointed at
      `True`. This is what actually differs between two checkers, and the docs
      now send readers here first. Its coupling to `RuleSupport/Support.lean` —
      a load-bearing invariant needs a matching field in the premise evidence —
      is recorded, since the two are decided together.
- [x] **The front-end theorems, one file each.** `ModelWf.lean` plus
      `Proofs/{TypePreservation,TranslationTypePreservation,NonVacuity,Canonicity}.lean`.
      Each is a leaf importing none of the others, so a `sorry` in one does not
      block the rest — which chaining them did, since the package builds with
      warnings as errors. `--theorems` selects which of the four are written.

      `ModelWf.lean` ships proven, and is the honest illustration of the limit:
      its proofs are the projections of the generated `model_wf`, so a change to
      `smt.eos` breaks them. Only `TranslationTypePreservation` can never be
      inherited — it is about `__eo_to_smt` for the user's operators. The rest
      could arrive proven *while the SMT-LIB semantics is stock*, which is what
      the `logos-smt` profile digest records.

      Closedness and variable-model results are deliberately absent: they are
      conditional on binders and belong with the extra invariant.
- [ ] **`CheckerCore.lean` is nearly F too.** Its differences from `CpcMini`'s
      are simp-lemma lists and one namespace qualifier — drift between two
      hand-maintained copies, not calculus-specific content. Worth confirming
      against upstream, since it would move another file out of the H column.

## 4h. Upstream regression, caught by dev mode

- [x] **ethosEoc3 tip `af638bb3` emitted `native_z_uneg` without defining it** —
      fixed upstream, verified 2026-08-30. CPC's generated `SmtModel.lean` called
      it nine times with nothing declaring it, so the package did not build.
      Hello was unaffected — it has no arithmetic — which is why a second,
      smaller calculus was worth having.

      At the current pin (`3cf1c03f`) the symbol does not appear at all, and
      `Cpc.SmtModel` and `Cpc.Spec` build. The escape hatch worked as designed
      in the meantime: pinning to a known-good commit kept CI green while the
      tip was broken.

## 4i. Leveraging Logos's modularity2

Merged upstream 2026-08-30. What it bought, applied here:

- [x] **Two files ported and shipped proven.**
      `Proofs/TypeDefaults.lean` (243 lines) and `Proofs/TypePredicates.lean`
      (36) from `Canonical/TypeDefaultBasic.lean` and
      `TypePreservation/Predicates.lean` — two of the six Logos now measures
      byte-identical across `Cpc` and `CpcMini`. They depend on nothing but the
      generated `SmtModel`, and were verified to build against a calculus that
      is not CPC.
- [x] **`Proofs/Canonicity.lean` closed.** The Boolean case proves in one line;
      the file ships finished for a calculus whose only literal kind is `Bool`.
- [x] **`Proofs/NonVacuity.lean` narrowed.** Was "construct a well-formed
      model"; is now "every well-formed type is inhabited by a canonical value",
      with the model construction reduced to bookkeeping over the two proven
      theorems in `TypeDefaults.lean`.
- [ ] **Adopt the `.eq_N` guard.** The reason `CheckerState.lean` became
      portable is that references to generated equation lemmas *by number*
      (`__smtx_typeof.eq_1`) were replaced with named theorems: arm numbering
      shifts when the signature changes. `scripts/check-proof-hygiene.sh` should
      reject `.eq_N` in hand-written files for the same reason. Note **212 of
      591** Logos rule proofs still use them, so the pattern is easy to fall
      into.
- [ ] **Adopt the soundness typecheck and its canary.** Logos's CI now
      typechecks `Checker.lean` and `ApiCorrect.lean` with the rule bridge
      stubbed, plus a liveness check so it cannot degrade into a no-op. That is
      how a generated checker could verify its soundness proof without building
      every rule — directly relevant to `Checker.lean` being *finished*.

## 5. Build and CI

- [ ] **A build script with a toolchain fallback.** Logos's `scripts/build.sh`
      plus `scripts/lean-toolchain-env.sh` fall back to the host C compiler and
      archiver where Lean's bundled Clang cannot run against the host glibc.
- [x] **Batched, resumable rule builds.** `scripts/build-rules.sh` in a
      generated checker: one rule per Lake invocation by default, `--batch-size`
      to trade memory for speed, resumable through Lake's cache. It builds only
      rules that are actually proven, since a `sorry` cannot build under
      warnings-as-errors and attempting all of them would bury the real
      question — after a regeneration, which existing proofs still hold?
- [x] **CI groups.** `scripts/run-ci.sh` with five: build, regress, ethos,
      regeneration, hygiene. The first four run by default and pass; hygiene is
      opt-in via `--hygiene-ci`. Deliberately no group builds every per-rule
      proof: that takes hours.
- [x] **Proof hygiene.** `scripts/check-proof-hygiene.sh`, textual and
      instant. Out of CI by default because a fresh checker is full of stubs;
      `--hygiene-ci` turns it on.
- [x] **A cut-down calculus.** `--mini`; measured 8s against 83s. Superseded
      note follows.
- [x] **Progress reporting.** `scripts/rule-status.sh` counts proven versus
      `sorry` rules and names what is left. Textual and instant, and it counts
      what is in the files rather than what has been built, so a proof counts as
      soon as it is written.
- [x] **Move off the anoieu pin** — done, 2026-12-06. The maintainer chose the
      contract form: `.github/workflows/anoieu.yml` calls anoieu's shared
      workflow at `main` with policy version 1, replacing the pin `dc2c613`
      (2026-08-31) that kanon's 2026-12-05 report card flagged. The contract-1
      checker reported 0 failures on this tree before the switch.
      [`docs/maintenance.md`](docs/maintenance.md) records the decision.
- [ ] **Size reporting**: Logos's `scripts/cpc-loc-summary.py` sizes the
      specification, the checker, the parser and the proof separately, which is
      how the shape of the development stays legible.

## 6. Stretch goals

Not on the critical path, and each would change what the framework *is* rather
than making it more complete.

- [ ] **Seed the checker layer from Logos, not just describe it.** The largest
      single win available: `Proofs/Checker.lean` is the same across Logos's
      two packages apart from two import lines, and `CheckerCore.lean` differs
      by 180 of its 1,120 — simp-lemma lists and one namespace qualifier, which
      is drift between two hand-maintained copies rather than calculus-specific
      content. Read at `be47912`, 2026-09-15. Shipping them
      would take a generated checker from "six obligations plus the rules" to
      "four plus the rules", and turn the soundness theorem from something the
      user proves into something they inherit. Blocked on upstream seeding them;
      tracked as item 5 of [docs/eoc-requests.md](docs/eoc-requests.md), which
      is the top of that list.

- [ ] **Use a verified reader in a generated checker.** Generated checkers'
      soundness theorems concern assumptions as parsed. Noesis now proves reader
      agreement on its initial fragments and has a standalone CPC integration
      with Kairos. The standalone project tracks the reader work.
      [Noesis roadmap](https://github.com/ajreynol/noesis/blob/d8320b9c92eea6759723fe11c5d1cee0c07b7df3/docs/spec.md#what-comes-next)

- [ ] **Check a proof against its original input problem.** The generated
      checker currently ignores `include` and `reference`. The next Noesis
      milestone is to extend Kairos's existing reference check to a theorem
      about original SMT-LIB text. Use that integration as evidence before
      deciding how the generator should support reference checking.

- [ ] **A second worked specification that is not CPC.** `new_checker/examples/hello` is
      minimal by design; CPC is enormous. Something in between — one real theory,
      a dozen rules — would exercise the parts of the template that neither
      currently reaches, and would be the honest test of whether this generalises
      or merely parameterises Logos.

- [ ] **Generate the rule-proof skeletons, not just the statements.** Many rule
      proofs in Logos follow a small number of shapes. If eoc emitted a proof
      sketch per shape rather than a bare `sorry`, the 591-file problem would
      change character. Speculative, and the payoff is unknown until someone has
      proven enough rules to see the shapes.

- [ ] **A native proof format** — Logos's second executable, `logos-native`
      (`MainNative.lean`, `Cpc/Native/`), reading an internal format instead of
      s-expressions. Deliberately not mimicked so far.

- [ ] **The written specification.** Logos's `docs/smt-model-definitions.tex`
      sets out the semantics and the correctness argument in prose, with the
      built PDF committed so it can be read without LaTeX. A generated checker
      has no equivalent, and for a verified artefact that is a real gap.

- [ ] **Performance.** Logos is explicit that it has not been optimized and is
      significantly slower than unverified checkers. Nothing here changes that.

## 7. Readiness for agent-driven development

The next real use of this framework is an AI agent driving a new checker from
generation to proofs. What that needs, and does not yet have.

- [x] **Portability, stated and tested** -- done, 2026-08-30. Linux is what the
      six-configuration CI runs on; a generate-install-build-check smoke test
      now runs on `macos-latest` beside it, so "works on macOS" is checked
      rather than assumed. Windows is WSL only. Requirements are listed in both
      READMEs instead of being discoverable only by hitting an error.

      The audit behind it: no bash 4 features anywhere (Apple ships 3.2),
      `sed -i.bak` rather than GNU `sed -i`, `nproc` with a `sysctl` fallback,
      `wget`/`curl` either way, and `cmake tar python3 git` checked before use.
      Two real gaps found and fixed -- `md5sum` is GNU-only, so the `logos-smt`
      profile entry silently read `no` on macOS (now `md5sum`, `md5` or
      `openssl`, verified to agree), and `build-rules.sh` invoked `lake`
      without checking for it.

- [ ] **A ratchet -- worth wanting, not yet worth specifying.** `sorry` is a
      warning rather than an error, and `hygiene` is deliberately not among the
      default CI groups -- both correct, because a fresh checker is nothing but
      `sorry` and a suite that is red by construction says nothing. The
      consequence is that **nothing stops work from going backwards**: an agent
      can add a `sorry`, weaken a statement, or strand a rule, and every CI
      group still passes.

      A recorded baseline -- a `sorry` count per file, checked in, that CI
      refuses to let grow -- is the obvious shape, and `rule-status.sh` and
      `check-proof-hygiene.sh` already produce the numbers. What is not obvious
      is what to count. A count that only ever falls punishes splitting one
      `sorry` into three smaller ones, which is usually progress; it says
      nothing about a statement weakened until it is trivial; and a rule whose
      proof is replaced by a vacuous one scores better than an honest stub.

      So this stays a goal rather than a plan. Cheap partial measures that do
      not need the general answer: fail CI when a file that had **no** `sorry`
      acquires one, and record which rules are discharged so a rule going back
      to `sorry` is visible.

- [x] **Carry a signature that is a tree of includes** -- done, 2026-08-30.
      A signature is normally written as a root `.eo` pulling in theories,
      programs and rule files, laid out however its author chose, and that is
      the shape the framework now keeps. `--signature` copies the include
      closure into `install/defs/` with its relative layout intact, and writes
      `install/defs/<Calculus>.eo` as a one-line root naming the signature's own
      root, so the installer has its fixed entry point without the tree being
      rewritten. Nothing is flattened and nothing is cached.

      Previously it copied the root file alone, so its relative `(include ...)`
      paths no longer resolved and the first install died inside ethos with
      `Couldn't open file`, naming a path that had never existed. Verified
      against a real multi-file signature: the includes resolve from inside the
      generated project.

      Note that `new_checker/examples/cpc/Cpc.eo` is *flattened*, and that is specific to
      Logos rather than the style this framework expects.

- [ ] **Surface compiler failures legibly.** When eoc fails, its C++ fatal
      error reaches the terminal interleaved with the installer's own progress
      lines -- the error prints *before* the step banner that explains what was
      being attempted, because one stream is buffered and the other is not. A
      person can work it out; an agent reading the tail of a log will
      mis-attribute it. Capture the compiler's output and report it under the
      step that ran.

- [ ] **Say what `logos-smt: no` means when there is no snapshot.** Generating
      from a bare signature ships no `install/defs/smt.eos`, so the install
      falls back to the compiler's own semantics -- which *is* the stock one --
      and the profile still reports `logos-smt no`. It under-claims rather than
      over-claims, so nothing is unsound, but it tells an agent the shipped
      proofs cannot be trusted when they can.

## 7b. Rough edges

Small, known, and none of them blocking. Kept here rather than in the README so
that "known limitations" there stays about substance.

- [ ] **`--indexed-ops` is recorded but not enforced.** The generator validates
      the value is 0-3 and writes it to `profile.conf`, and the installer checks
      it against what the compiler emitted -- but nothing acts on a mismatch
      beyond reporting it, because the compiler decides arity emission from the
      signature.

      *The validation itself ran too late and was moved, 2026-09-17.* It sat
      after `profile.conf` had been written, so `--indexed-ops 9` left a
      half-generated project behind and the corrected run was then refused as
      "already exists" -- the second run reporting the first run's mess rather
      than the user's mistake. Every fixed-set option is now checked before
      anything is written.
- [x] **`--theorems` rejects a name it does not know** -- fixed 2026-09-17.
      There was a `case` over `all` and `none` with no default branch, which did
      nothing at all, so `--theorems modelwf,nonvaccuity` was accepted and the
      misspelled theorem silently dropped. `none` is a legitimate setting, so
      nothing downstream could tell a typo from a choice. The four names, `all`
      and `none` are now checked, `all` and `none` have to stand alone, and an
      empty entry is refused.
- [ ] **A calculus compiled with `--rules` needs `=>` in its signature.** The
      trimming stage that runs for a rule subset -- which is what
      `install-<calc>.sh --mini` does -- fails with
      `Could not find target definition "=>"` if the signature has no
      implication, even when no rule uses one. The starter signature declares
      one for this reason.
- [ ] **`--theorems` cannot remove `TypeDefaults` or `TypePredicates`.** They
      are always generated: they are proven, and `NonVacuity.lean` builds on
      them.
- [x] **The `parser` row no longer reports a disagreement that was not one** --
      fixed 2026-09-17. It took its *detected* value from the install run's own
      `--no-parser` flag rather than from anything the compiler emitted, so a
      plain `./install-<calc>.sh` on a `--no-parser` checker disagreed with a
      `profile.conf` that was right and printed the "the record of it is what is
      wrong" note about it. Nothing detects this one and nothing can: it is the
      only *choice* in the file. The row now says so, and `profile.conf` and the
      README's profile table say `declared` rather than `derived`.

- [ ] **`--no-parser` does not yet produce a checker that builds, and the
      install has been hiding it.** Found 2026-09-17 while fixing the row above.

      A plain `./install-<calc>.sh` installs the parser whatever
      `profile.conf` says, so a checker generated with `--no-parser` gets one
      back and builds. Make the install honour the record and `Hello/Api.lean`
      fails at `Unknown identifier 'parseProof'`: `check_proof` calls it
      unconditionally, and only the generated parser defines it. `Main.lean`,
      the four parse-hypothesis theorems in `ApiChecks.lean` and the one in
      `ApiCorrect.lean` are on the same path.

      **So CI's `Renamed` configuration does not test what it looks like it
      tests.** It generates with `--no-parser` and then installs a parser, which
      exercises the generator's option and not the checker the option describes.

      The install now *says* it is overriding the record rather than doing it
      silently. What it cannot do is decide the real question, which is a design
      one and a person's: a checker driven programmatically owes no
      `check_proof`, so `--no-parser` should render an API without it -- and
      that means a second shape for four files that are currently shipped
      proven, and a smaller theorem for a checker that takes that shape.

## What is not on this list

Choosing the calculus. That is the user's, and it is the whole reason this
repository exists: `new_checker/examples/cpc` is one specification, and the point is that
it is replaceable.
