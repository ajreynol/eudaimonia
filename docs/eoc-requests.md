# Notes for the eoc developer

> Current baseline (2026-12-10): generated checkers use Ethos `e13c7a42` (on
> Ethos `main`), Logos `c88e4c2d` with the SMT-LIB semantics of Logos #566, and
> Lean 4.36.0. Items marked **done** keep the measurements they were written
> with, taken at the pin of their date. See the
> [current limitations](limitations.md) for remaining obligations.

What a *template* for Logos-like checkers needs from `ethos-eoc`, and why.

Eudaimonia generates a checker for a calculus that is not CPC. Everything it
knows about the calculus arrives through eoc, so where eoc cannot express a
distinction, the template cannot either — it can only describe it in prose and
hope the reader acts on it. This file is the list of those places.

Each item states the evidence, since several of them look like template
problems until you look at what is emitted.

Companion document:
[`docs/modularity.md`](https://github.com/cvc5/logos/blob/main/docs/modularity.md)
in Logos, written from that side. Where the two overlap it is noted; the two
lists agree.

---

## Priority

Open requests, checked against `e13c7a42` on 2026-12-10. The first four are
small, and each would remove a workaround here or code that nothing uses.

| | item | size | what it changes here |
| --- | --- | --- | --- |
| 1 | [9. The Lean of a datatype-free calculus does not parse](#9-the-lean-of-a-datatype-free-calculus-does-not-parse) | one template, plus a Lean build in the test suite | `drop_empty_mutual` goes |
| 2 | [10. Trim the built-in programs under `--all`](#10-trim-the-built-in-programs-under---all) | one more stage, prototyped | 569 of the 915 lines of Hello's core go |
| 3 | [4b. The dispatcher's catch-all branch](#4b-emit-the-dispatchers-catch-all-branch-conditionally) | a few lines | `normalize_dispatcher` goes |
| 4 | [11. Let an excluded feature win over `:keep`](#11-let-an-excluded-feature-win-over-keep) | small | one `smt.eos` serves every calculus, and the generator stops editing it |
| 5 | [12. Say what was emitted](#12-say-what-was-emitted) | small | the installer stops reading the profile out of Lean text |
| 6 | [7. Conjoin in `SmtTerm`](#7-conjoin-in-smtterm-not-in-the-users-term) | 21 sites, most of them in Logos | the signature contract becomes empty |
| 7 | [6. Stabilize the SMT-LIB model](#6-stabilize-the-smt-lib-model) | large, and reframed by #325 | theory proofs could be shared |

Items 1, 1b, 1c, 2 and 3 are done. Item 4 is delivered and not yet adopted
here, item 8 no longer needs anything, and what is left of item 5 is a question
for Logos rather than for eoc.

---

## 1. Emit feature machinery conditionally — **done** (ethos #325, 2026-12-10)

**What landed.** Types, values and literals of a theory are emitted when the
calculus reaches them, with nothing to declare. Datatypes are excluded by
`(define-feature datatypes :exclude)` in the calculus's `.eos`, because a proof
may declare one its signature never mentions, which is a distinction the
request below missed.

Total lines of generated Lean, at the old pin and the new one:

| calculus | `604726b5` | `e13c7a42` | and without datatypes |
| --- | ---: | ---: | ---: |
| `Hello` | 2,893 | 2,561 | 2,065 |
| `Scoped` | 2,924 | 2,592 | 2,096 |
| `CpcMini` | 2,409 | 2,138 | — |
| `Cpc` | 17,349 | 17,349, byte-identical | — |

`SmtType` for `Hello` without datatypes is `None`, `Bool`, `USort` and
`FunType`.

**Adopted here the same day.** `--[no-]datatypes` is now a switch that writes
that form, and the profile entry went from *declared* to *derived*, as the last
paragraph of this item predicted. The proofs that ship proven hold for any
subset of the theories: they were compiled for five calculi covering integers,
arrays, bit-vectors, strings and sets, each with and without datatypes, and for
`Cpc` and `CpcMini`.

**What is left of it** is in items 9 to 12. The binder machinery is still
unconditional and is *not* asked for: variables are on 26 lines of Hello's
generated Lean, and the checker tests every pushed assumption for closedness.

The original request follows.

**The ask:** let what eoc emits depend on what the signature actually uses.

**Evidence.** `plugins/lean_meta/lean_meta_checker_term.lean` is a fixed
template. It declares

```lean
inductive Term : Type where …
inductive DatatypeDecl : Type where
  | nil : DatatypeDecl
  | cons : native_String -> Datatype -> DatatypeDecl -> DatatypeDecl
```

unconditionally — `DatatypeDecl`, `Datatype` and `DatatypeCons` are written out
with literal constructors, not behind a placeholder — and they appear again in
the fixed `lean_meta_smt_model_defs.lean`, `lean_meta_smt_value_order.lean` and
`lean_meta_parser.lean`.

To be precise about what is and is not conditional: `Term`'s own constructor
list *is* a placeholder (`$LEAN_TERM_DEF$`), so whether `Term.DatatypeType` is
emitted for a datatype-free signature is untested here — there was no such
signature to hand. The three support inductives above are unconditional
regardless, and so is everything downstream that matches on them.

Roughly 330 lines of a generated CPC package mention datatypes:

| module | lines mentioning datatypes | of |
| ------ | -------------------------: | -: |
| `Logos.lean` | 140 | 10,488 |
| `SmtModel.lean` | 85 | 2,183 |
| `Parser.lean` | 31 | 2,047 |
| `Spec.lean` | 31 | 472 |
| `SmtModelDefs.lean` | 17 | 294 |
| `LogosTerm.lean` | 16 | 309 |
| `SmtValueOrder.lean` | 11 | 153 |

**Why it matters more than the line count.** The generated lines are cheap; what
is not cheap is that they must be *reasoned about*. A calculus with no datatypes
still gets datatype cases in `__eo_to_smt` and `__smtx_typeof`, and so still owes
translation and type-preservation proofs for them — in a layer that is already
the dominant cost (93,530 lines against a 4,474-line checker layer in Cpc; see
`modularity.md` TODO 5).

**Shape of the fix.** Key emission on what the signature declares — which is
exactly what item 1b now does for indexed operators, so the mechanism exists and
the question is what else to point it at. Datatypes are the clearest remaining
case: `declare-datatypes` is present or it is not. Then binder machinery
(`Term.Var`, closedness), and plausibly whole theories.

**Measured, no longer guessed.** `new_checker/examples/hello` in Eudaimonia is a
datatype-free signature with no literals beyond `Bool` — three declared
constants and one rule. There was no such signature when this was first
written, so `Term`'s constructor list could only be guessed at. Compiling it
settles it:

| constructor | in Hello's term module | Hello's signature declares it |
| ----------- | ---------------------: | ----------------------------- |
| `DatatypeType`, `DtCons`, `DtSel` | present | no |
| `DatatypeDecl` | present | no |
| `Numeral`, `Rational`, `Binary` | present | no |

**370 of Hello's 2,395 generated lines — 15% — are datatype or literal
machinery for a calculus that has neither.** Item 1b shows the mechanism to fix
this exists; it is simply not pointed here yet.

**What the template already does.** `install/defs/profile.conf` in a generated
checker records the answers, including `PROFILE_DATATYPES` and
`PROFILE_BINDERS`. They are marked *declared* rather than *derived*, precisely
because nothing in the emitted output distinguishes them today. If eoc gains
conditional emission, those keys are what a generated checker would key on, and
they become derivable at the same moment.

## 1b. Indexed operators — **done** (ethosEoc3, 2026-08-30)

`UserOp<n>` and the matching `Term.UOp<n>` are now emitted only for an arity the
signature uses. Verified here:

| package | indexed arities used | `UserOp1/2/3` | `LogosTerm.lean` | `UOp1/2/3` mentions in the core |
| ------- | -------------------: | ------------- | ---------------: | ------------------------------: |
| `Cpc` | 3 | 14 / 4 / 2 | 305 | 260 |
| `CpcMini` | 0 | **absent** | 105 | **0** |
| `Hello` | 0 | **absent** | 99 | **0** |

Two things worth recording about the shape of the fix:

- **It keys on the compiled rule set, not just the signature.** `CpcMini` is
  CPC's own signature reduced to five rules, and it now sheds all three arities.
  That is the more useful behaviour and not the obvious one.
- **Absence is the signal.** The placeholder `| None` constructor is gone, so a
  consumer reads the answer off which enums exist. Eudaimonia's `indexed-ops`
  profile check was updated accordingly, and still tolerates a placeholder if it
  meets one.

This is the first item on this list to land, and it is the proof that the list
is worth keeping: the request was written from measurements, and the fix
matched them.

## 1c. The input assumption format — **done** (Logos #459, 2026-08-31)

`__eo_invoke_assume_list` took a proof's assumptions as an `and`-chain
terminated by `true`, with a catch-all sending anything else to `Stuck`. It now
takes a `CArgList`:

```lean
def __eo_invoke_assume_list (S : CState) : CArgList -> CState
  | CArgList.nil => S
  | (CArgList.cons F as) => (__eo_push_input_assume_check ... F (__eo_invoke_assume_list S as))
```

`eo_is_refutation` and `__eo_checker_is_refutation` are retyped with it. What it
buys a template, in order of how much it matters here:

- **Running a proof no longer touches the signature.** Assumptions in as a
  `CArgList`, commands in as a `CCmdList`, both structural. The contract's reach
  shrinks from *performing* a run to *stating* what one establishes.
- **`ValidAssumptionList` is gone** — the predicate, its two derivation
  theorems, and the hypothesis they were threaded through. 64 lines off
  `CheckerState.lean` per package, in exactly the layer item 5 wants seeded.
- **`TranslatableAssumptionList` collapses** to an `abbrev` for
  `cArgListTranslationOk`: input assumptions and a rule's arguments are the same
  shape, so one predicate serves both.
- **The malformed-input case goes with it.** There is no longer a `Stuck` arm
  for an input that is not an `and`-chain, because there is no longer a shape to
  get wrong.

**What it does not do.** `and` is still assumed. `argListAssumes`
(`Proofs/Assumptions.lean`) folds the list into the conjunction the conclusion is
about, and `stateAssumes` / `statePushes` / `stateProvens` still fold the proof
stack with it. Both signature-contract checks stand unchanged, and
`modularity.md` still lists `and` under hard-coded symbols. Item 7 is what would
finish the job.

Adopted here by bumping the pin to `406b5499`, which is what Logos main carries.

## 2. Put `--calc-name` and `--smt-semantics` on `main` — **done** (0.2.4, 2026-09-11)

**The ask was:** these two options are what make a template possible rather
than a fork of Logos, and they existed only on the `ethosEoc3` branch.

- `--calc-name` — what the generated Lean calls the calculus. Without it the
  name comes from the signature's file name, so the calculus name stops being
  the user's to choose.
- `--smt-semantics` — the SMT-LIB semantics the calculus is read against, which
  is one of the three files a specification consists of.

**What landed.** Both are argparse options of `main`'s `tools/eoc/driver.py` as
of `8dc85c4d`, together with `--semantics` and `--no-parser` — the four this
template checks a fetched tree for before building. The eoc work reaches `main`
as squashed releases, so `git log main..ethosEoc3` still lists the branch's own
commits while `tools/eoc/*.py` and `plugins/` are byte-identical on the two;
the branch's only extra content under `tools/eoc/` is ten CPC driver scripts
nothing here calls.

**Taken, 2026-09-16.** The pin is `8dc85c4d` and `ETHOS_BRANCH` is `main`, so a
generated checker no longer pins a development branch and the reproducible-build
claim is one a reader can check against a release.

**Since #325** the eoc work lands on `main` directly, and `ethosEoc3` has not
moved since 2026-11-21. `.github/workflows/smt-drift.yml`, which watched that
branch for lead time, now watches `main`.

## 3. Diagnose a premise-list operator with no nil — **done** (`b023960d`, 2026-08-29)

**The ask was:** eoc knows both halves of this and could say so; it emitted
silently broken code instead.

**The evidence was.** Compile CPC with `and` declared `(-> Bool Bool Bool)`
instead of `(-> Bool Bool Bool) :right-assoc-nil true`. The compiler succeeded,
and the output contained

- **11** call sites of `__eo_mk_premise_list (Term.UOp UserOp.and)`, emitted for
  the rules that gather `:list` premises with `and`; and
- **0** arms of `__eo_nil` for `and`, because the arm exists only by virtue of
  the attribute.

Every one of those rules went `Stuck` at run time, and nothing warned.

**What landed**, in `DesugarChecker::` of
`plugins/desugar/desugar_checker.cpp`, exactly where the request said both
halves were in hand — the rule asks for the operator, the operator says whether
it has a nil:

```
DesugarChecker: proof rule R gathers its premises with OP, which declares no
nil; mark OP :right-assoc-nil or :left-assoc-nil, or give the rule its premises
individually
```

**Noticed 2026-09-17, while moving the pin, and not caused by it.** The commit
is dated 2026-08-29 and the diagnostic is present at `3cf1c03f`, at `406b5499`
and at the current pin, so this was already satisfied under the pin this page
was written against. It is recorded as a stale entry rather than a win.

**What it leaves for the checker here, which is narrower than it was.** The
compiler tests `isListNilAttr` — that *some* nil attribute is present, one of
`:left-assoc-nil`, `:right-assoc-nil`, `:left-assoc-ns-nil`,
`:right-assoc-ns-nil` — and says nothing about what the nil *is*. The contract
check in `install/install-<calc>.sh` greps for the arm returning
`Term.Boolean true`. So the two divide cleanly, and neither is redundant:

| case | caught by | when |
| --- | --- | --- |
| `and` gathers premise lists and has no nil attribute at all | the compiler | during desugar, before anything is emitted |
| `and` has a nil attribute whose unit is not `true` | the contract check here | after the compile, against emitted Lean |

The second is the one this repository still has to make for itself, and it is
the one the signature contract is actually about.

Worth keeping from the original entry: the attribute is not a core requirement.
With plain binary `and`, the input assumption list, the refutation test and the
SMT translation are all unchanged — the checker core never uses the nil. Only
`:list`-premise rules do. So the diagnostic is conditional, not a blanket
requirement that `and` carry a nil.

## 4. Generate `cmdTranslationOk` per rule — **delivered upstream, not yet adopted here** (Logos #542)

**Update, 2026-12-06.** ethos-eoc now emits `CmdTranslation.lean`: the
translation side conditions of a proof, with what each rule asks of its
arguments inferred from the types the rule declares and from
`define-rule <rule> :args (...)` in the `.eos`. Logos `c88e4c2d` builds
`cmdTranslationOk` from it. Generated checkers here install the file from the
pinned compiler but still state the generic conditions in
`TranslationChecks.lean`; adopting the generated ones is a TODO item. The
original request follows.


Same as `modularity.md` TODO 1, seen from this side. `Cpc/Proofs/Assumptions.lean`
is a 257-line hand-maintained table naming 32 rules, and it is the only
hand-written non-rule file in Logos that mentions a rule — while appearing in
the hypothesis of the top-level soundness theorem.

Eudaimonia seeds a generated checker from `CpcMini`'s generic 44-line version
instead, whose `cmdTranslationOk` names no rule. That is the right default, and
it will stop being sufficient the moment a rule needs a stronger condition —
which is discovered while proving the rule, so it has to be *declared in the
rule file* rather than derived from the signature.

If the rule stub template emitted
`def cmd_step_<rule>_args_ok : CArgList → Prop := fun _ => True` and eoc
generated the dispatch, a generated checker would never need to hand-maintain
that table at all.

## 4b. Emit the dispatcher's catch-all branch conditionally

**Still open at `e13c7a42`.** Both branches are literal text in
`plugins/lean_meta/lean_meta_rule_lemmas.lean`. The installer works around it:
`normalize_dispatcher` removes a wildcard when the explicit branches cover
every rule, so `Proofs/RuleLemmas.lean` is in a generated checker's CI. The
request is to make that rewriting of generated Lean unnecessary.

`RuleLemmas.lean` dispatches over the rule enum and closes with a wildcard:

```lean
  cases r with
  | contra => ...
  -- Every rule unsupported by plain `step` reduces definitionally to `Stuck`.
  | _ =>
      exact False.elim (hProg rfl)
```

The branch is emitted unconditionally. When every rule of the calculus is a
plain `step` rule the enum is already exhausted, and Lean rejects it:

```
error: Wildcard alternative is not needed
```

It is an error from the `cases` elaborator rather than a lint, so nothing on the
consumer side suppresses it — `set_option match.ignoreUnusedAlts true` does not
apply.

**The fix:** emit the wildcard only when the `cases` does not already cover
every constructor — that is, when at least one rule is not handled by the arm
being generated. Both dispatchers need it (`step` and `step_pop`).

This bites exactly the calculi most likely to be someone's first: a starter
signature whose rules are all plain `step` rules. A calculus with a `step_pop`
rule compiles today, which is what Eudaimonia's CI uses to keep the checker
layer honest.

## 5. Seed the checker layer as templates — **done here, one question left for Logos**

**Update, 2026-12-10.** Since the 2026-12-06 baseline this repository seeds
`Checker.lean`, `CheckerState.lean`, `CheckerCore.lean` and
`RuleSupport/Contract.lean` from Logos itself, so nothing here waits on eoc. The
rest of this item, making `Checker.lean` take its two rule-bridge theorems as
hypotheses, is about a Logos file and was carried there as `D12`.

`modularity.md` TODO 2. From this side it is the missing third file category: a
generated project sorts files into **G** (generated, overwritten) and **F**
(copied in complete). The checker layer wants to be F and is not.

`Cpc/Proofs/Checker.lean` is byte-identical to `CpcMini`'s modulo the package
name, names no `CRule` and no `UserOp`, and uses three `Term` constructors. It
is ready to be seeded. `CheckerState.lean`, `RuleSupport/Contract.lean` and a
generic `Assumptions.lean` are the rest of the set.

### The rule seam is already calculus-independent — measured

The compiler emits every rule proof against a fixed vocabulary of **eight
names**, and nothing else:

    AllHaveBoolType   AllHaveSmtTranslation   AllTypeofBool   cmdTranslationOk
    premiseTermList   RuleProofs.eo_has_smt_translation
    StepRuleProperties   StepPopRuleProperties

Across **595 generated rule files in three calculi** — CPC's 591, plus a
3-rule and a 1-rule signature — the statements collapse to exactly **two
shapes**, byte-identical apart from the rule's own constructor name: one for
`step`, one for `step_pop`. Nothing in a rule statement varies with the
calculus.

So `RuleSupport/Contract.lean` is not merely *a* candidate for seeding — the
compiler already fixes its entire interface, and every consumer of it is
generated by the compiler too. Eudaimonia currently ships a stub
(`new_checker/templates/pkg/Proofs/RuleSupport/Support.lean.in`) that defines the
hypotheses for real and leaves the two obligations as an **empty proposition**,
so rule files compile while remaining impossible to close except with `sorry`.
That is enough to build rules, but the shape of the obligation is a decision the
compiler is really the one making.

### What `RuleLemmas.lean` needs, and does not get

The dispatcher is generated *with its proof bodies*, and those bodies reference
a checker layer that no generated file defines:

| needed by `RuleLemmas.lean` | kind |
| --- | --- |
| `checkerTypeInvariant`, `checkerTranslationInvariant`, `checkerLocalTruthInvariant`, `checkerAssumptionStabilityInvariant` | state invariants |
| `CmdStepFacts`, `stateStepPopSuffix` | the dispatcher's own vocabulary |
| `premiseTermList_has_{bool_type, smt_translation, typeof_bool}` | 3 bridge lemmas |
| `cmd_step{,_pop}_facts_of_rule_properties` | 2 bridge lemmas |
| `checker{Type,Translation}Invariant_head_assume_push` | 2 invariant-maintenance lemmas |
| `checker{Type,Translation}Invariant_of_stateStepPopSuffix` | 2 invariant-maintenance lemmas |
| `term_ne_stuck_of_typeof_bool` | in Logos, part of `Contract.lean` |

In Logos these live in `Proofs/CheckerCore.lean` (1,123 lines; 246 lines of diff
between Cpc and CpcMini) and `RuleSupport/Contract.lean`. A generated checker
gets neither, so `RuleLemmas.lean` cannot compile no matter how its rules are
stubbed — and `Checker.lean` and `ApiCorrect` sit downstream of it.

This is the concrete content of "seed the checker layer": generating a file that
*uses* these names while generating nothing that *defines* them is the gap.

### What actually blocks it, measured

Taking the transitive closure of `CpcMini/Proofs/Checker.lean` — the smaller
package, so the honest lower bound — gives **15,868 hand-written lines across 25
files**. Two distinct obstacles, and they are very different in character.

**(a) The semantics layer, and it is small.** The closure reaches
`Proofs/Translation/` and `Proofs/TypePreservation/` — 10,880 of those lines —
through exactly one import: `Proofs/Common.lean`. But `Common.lean` uses only
**15 distinct names** from them, and two of those are
`eo_to_smt_well_typed_and_typeof_implies_smt_type` and
`eo_to_smt_non_none_and_typeof_bool_implies_smt_bool` — the front-end theorems a
generated checker already declares.

So this is not a 10,880-line dependency. It is a 15-name interface, and a
seeded checker layer could rest on the consumer's front-end stubs instead of on
Logos's developments. That leaves ~4,988 lines of genuine checker layer to seed.

**(b) The rule set, and this one is structural.**
`Proofs/RuleLemmas.lean` does a non-public `import Cpc.Proofs.Rules.X` for
**every one of the 591 rules**, and `Checker.lean` imports `RuleLemmas`. So
`Checker.lean` cannot be *built* until every rule proof compiles — which in a
freshly generated checker is never, since every rule is a `sorry`.

No amount of seeding fixes that. It is why Logos excludes `Checker` and
`ApiCorrect` from CI, and why `modularity.md` TODO 7 added a canary that
typechecks `Checker.lean` with the two bridge theorems replaced by `sorry`.

That canary is **done and passing** — `scripts/check-checker-soundness.sh`,
about a second, covering `ApiCorrect.lean` too, reading the two stubbed
signatures out of `RuleLemmas.lean` rather than hard-coding them. Which means
Logos has already demonstrated the thing the fix below depends on: the
soundness proof needs those two *signatures* and not the rule proofs.

### The fix that would work

`Checker.lean` uses **two** theorems from `RuleLemmas` —
`cmd_step_proven_facts_of_invariants` and
`cmd_step_pop_proven_facts_of_invariants` — and they are the *only* thing it
takes from there; nothing else in the package names either one.

Take them as hypotheses rather than imports. `Checker.lean` then depends on no
rule, builds standalone and proven, and the application to a particular rule set
happens where `RuleLemmas` is: at the point that actually knows the rules.

It would make `Checker.lean` genuinely what it already almost is — a proof about
a stack machine, parameterized over "the rules do what they claim" — and it is
the precondition for a generated checker ever shipping it proven.

**Measured 2026-09-17, because "four places" undersold it.** Against
`CpcMini/Proofs/Checker.lean` at logos `be479120`:

| | |
| --- | --: |
| the file | **901** lines, not 1,063 — and byte-identical to `Cpc`'s, which is also 901 |
| call sites of the two theorems | **4** (lines 65, 148, 209, 343) |
| declarations that *directly* need them | **4** of 25 |
| declarations that need them **transitively** | **15** of 25 |
| declarations unaffected | 10 — the whole `typeInvariant` and `shapeInvariant` family |

So the edit is four lines and the *signature change* is fifteen theorems, one of
which is `correct___eo_is_refutation` — the top-level theorem the entire public
API rests on (`Api.lean`, `ApiCorrect.lean`, `ApiChecks.lean`, `Native.lean`,
`Native/Correct.lean` all name it). Parameterizing it means the soundness
statement becomes conditional on the rule bridge.

**That is the right shape rather than a cost to avoid** — a checker *is* sound
if its rules are, and saying so in the statement is more honest than hiding it
in an import. But it is a change to the public statement of soundness in
somebody else's verified development, not a local tidy-up, and it should be
proposed as that. The four-call-site framing is what makes it sound like a
patch.

**Carried, 2026-09-17**, as [`discussion.md`](discussion.md) `D12`, to logos
rather than to eoc — the file is Logos's and so is the theorem. The topic leads
with their own canary rather than with our measurement, because the canary is
the stronger evidence and it is theirs.

It also subsumes TODO 7's canary: a `Checker.lean` that does not import the
rules is checked by every ordinary build, so no canary is needed.

## 6. Stabilize the SMT-LIB model

`modularity.md` TODO 5.

**Update, 2026-12-10.** #325 went the other way, deliberately: the model now
follows the calculus more closely, so two checkers share less of it than
before. That is the better trade for a small calculus, and it changes what this
item should ask for. The alternative to one fixed model is *proofs that hold
for any subset of it*. Logos #566 writes its type-default proofs that way and
the copies here extend that to calculi without datatypes, at about 150 lines.
Whether the larger theory proofs can be written so has not been tried. Until it
is, this is an open question rather than a request.

**Evidence from this side.** Compilation *configures* the model. `CpcMini` and
`Cpc` compile from the same signature and differ only in rule count, yet:

| module | CpcMini | Cpc |
| ------ | ------: | --: |
| `SmtModel.lean` | 743 | 2,186 |
| `Spec.lean` | 105 | 475 |
| `SmtModelDefs.lean` | 171 | 297 |
| `LogosTerm.lean` | 135 | 312 |
| `SmtEval.lean` | 74 | 175 |
| `SmtValueOrder.lean` | 156 | 156 |

Only `SmtValueOrder` is invariant. So a proof file that never names an operator
is still *stated about* an `SmtModel` that varies with the signature, and
byte-identity between packages buys **template** reuse rather than library
reuse: the same text about two different types.

`SmtModel.lean` is a formalization of SMT-LIB, not of any calculus. A shared
library with per-package pruning as an optimization is what would let two
checkers share the theory proofs — and it is the precondition for items 1 and 5
paying off, so it sequences first.

---

---

## 7. Conjoin in `SmtTerm`, not in the user's `Term`

**The ask:** build the checker's conjunctions out of `SmtTerm.and` instead of
`Term.UOp UserOp.and`. That empties the signature contract.

**The observation this rests on.** `SmtTerm.and` and `SmtTerm.Boolean` are
constructors of the **fixed SMT-LIB formalization** (`SmtModelDefs.lean`, from
`smt.eos`). They are present in every generated package whatever the signature
declares — unlike `UserOp.and`, which exists only because a signature declared
it. The conjunction has to happen somewhere; it does not have to happen in the
calculus's own algebra.

**Where `and` still is**, after item 1c:

| site | count | what names `and` |
| ---- | ----: | ---------------- |
| `Proofs/Assumptions.lean` | 1 | `argListAssumes`, the conclusion's conjunction |
| `Proofs/CheckerState.lean` | 11 | `stateAssumes` / `statePushes` / `stateProvens` and their lemmas |
| `Proofs/Common.lean` | 7 | `__eo_to_smt` of `and`, its Bool typing, its interpretation |
| `Proofs/CheckerCore.lean` | 2 | two `eo_interprets` steps |

All 21 are the same shape: `Term.Apply (Term.Apply (Term.UOp UserOp.and) X) Y`.

**Shape of the fix.** `eo_satisfiability` is already *defined* as satisfiability
of the translation (`Cpc/Spec.lean`):

```lean
def eo_satisfiability (t : Term) (b : Bool) : Prop :=
  (smt_satisfiability (__eo_to_smt t) b)
```

So the conclusion `eo_satisfiability (argListAssumes F) false` unfolds to
`smt_satisfiability (__eo_to_smt (argListAssumes F)) false`. Replace

```lean
def argListAssumes : CArgList -> Term
  | CArgList.nil => Term.Boolean true
  | CArgList.cons A as =>
      Term.Apply (Term.Apply (Term.UOp UserOp.and) A) (argListAssumes as)
```

with the same fold one layer down, and conclude about it directly:

```lean
def argListAssumesSmt : CArgList -> SmtTerm
  | CArgList.nil => SmtTerm.Boolean true
  | CArgList.cons A as => SmtTerm.and (__eo_to_smt A) (argListAssumesSmt as)

theorem correct___eo_is_refutation (F : CArgList) (pf : CCmdList) : ...
  smt_satisfiability (argListAssumesSmt F) false
```

The two statements agree exactly when
`__eo_to_smt (and A B) = SmtTerm.and (__eo_to_smt A) (__eo_to_smt B)` — which is
*precisely* contract check 2. So this is the same theorem under the contract, and
it no longer needs the contract in order to mean the right thing. The stack folds
are the same move: `stateAssumes : CState -> SmtTerm`, and `Common.lean`'s seven
lemmas become facts about the fixed semantics rather than about the calculus.

**What it unlocks.** Both `and` entries leave the contract, and
`install-<calc>.sh` stops checking them — not because they went unchecked, but
because the seam is gone. A calculus would then need **no declared operator at
all**: only the Bool literals, which are Eunoia builtins. A signature could be
one rule over uninterpreted propositions. That is the point at which "bring your
own calculus" has no asterisk on it.

**The objection, and the answer.** Stating the conclusion in `SmtTerm` makes it a
claim about the translation rather than about the user's own language. But
`eo_satisfiability` is *already* that claim by definition, and every rule proof
already interprets terms only through `__eo_to_smt`. Nothing is weakened; the
statement stops routing through an operator that only some signatures have.

**Cost.** Not free — 21 sites, and `Common.lean`'s lemmas are load-bearing in the
invariant proofs. Worth scoping before committing. The `argListAssumes` site
alone is small and removes contract check 2 on its own; the stack folds are what
remove check 1.

## 8. Keep generated induction principles stable, or name their cases — **no longer needed**

**Update, 2026-12-10.** Logos now states its own principle,
`type_default_induct`, in the proof file, and the proofs seeded here use that
one. No seeded file uses a generated `.induct` principle any more, so a change
in case order cannot reach them. The original request follows.

**The ask:** when the shape of a generated definition changes, do not silently
permute the cases of the induction principle it produces.

**Evidence.** Bumping the pin `3cf1c03f` → `406b5499` reordered the cases of
`__smtx_type_default.induct`: the datatype case moved from first to tenth,
with the count unchanged at 21. Nothing else about the proof needed to change —
relocating one bullet fixed it.

**Why it matters here.** `Proofs/TypeDefaults.lean` is one of the files
Eudaimonia ships **proven**, ported from Logos and byte-identical between `Cpc`
and `CpcMini`. It discharges the principle with `refine ... ?_ ?_ ... ?_` and 21
positional bullets, because the cases have no stable names to bind. A permutation
therefore lands every bullet on the wrong goal, and the errors it produces
(`introN failed`, eight `unsolved goals`) point at the tactics rather than at the
cause.

**Why it is on this list rather than being ours to absorb.** Item 5 is a request
to seed the checker layer from templates. A template can only stay proven across
a compiler bump if the generated interfaces it is written against are stable.
This is the first measured instance of that not holding, and it landed in exactly
the layer item 5 is about.

**Either fix works:** keep the case order derived from the constructor order of
the type rather than from emission order, or emit the principle with named cases
so consumers can write `case datatype => ...` and be immune to the ordering.

## 9. The Lean of a datatype-free calculus does not parse

**The ask:** do not write a `mutual` block with nothing in it, and compile the
Lean of the small test signatures.

**Evidence.** `plugins/lean_meta/lean_meta_smt_translate.lean` ends with

```lean
mutual

$LEAN_EO_IS_OBJ_DEFS$

end
```

The placeholder holds the programs that transform a datatype. With
`(define-feature datatypes :exclude)` there are none, the block is empty, and
Lean 4.36.0 rejects the module:

```
error: Hello/SmtTranslate.lean:56:0: unexpected end
```

So no datatype-free calculus builds as emitted. Ethos's own
`tools/eoc/test/propositional.eo`, compiled with `propositional.eos` and
`--all`, gives the same empty block.

**Either fix works:** emit the block only when the placeholder has content, or
mark it `$begin datatypes` / `$end datatypes` as the other templates do.

**The second half matters more.** #325 says that the generated Lean of its two
new signatures has not been compiled. `propositional.eo` is one of them, so a
Lean build of it in `tools/eoc/test/regress.py` would have caught this, and
would catch the next one. Its translation modules need Lean and neither Logos
nor Mathlib; only `SmtReal` and `SmtModel` import Mathlib.

**The workaround here** is `drop_empty_mutual` in
`install/install-<calc>.sh`.

## 10. Trim the built-in programs under `--all`

**The ask:** run the last `trim-defs` stage for `lean --all` too.

**Evidence.** `driver.py lean` with named rules runs `trim-defs` a second time
after `model-smt`, keeping what those rules, `$eo_nil` and `$eo_typeof` reach.
With `--all` it does not, so every calculus gets every `__eo_` built-in. For
`Hello`, 83 of the 118 `__eo_` programs in `Logos.lean` are reached by nothing:
the arithmetic, bit-vector, string and list built-ins, for a calculus whose
only type is `Bool`.

**Prototyped, and it works.** Adding that stage to the `--all` path, keeping
every `$eo_prog_*` plus the same two names:

| calculus | `Logos.lean` now | with the trim | all generated Lean |
| --- | ---: | ---: | ---: |
| `Hello`, no datatypes | 915 | 346 | 2,065 → 1,416 |
| `Scoped` | 993 | 433 | 2,592 → 1,928 |
| `Cpc` | 11,026 | 10,978 | 17,349 → 17,174 |

Symbols that are declared and used by no rule survive, as they must, since a
proof may use them. Checkers generated from the trimmed `Hello` and `Scoped`
pass their own CI: build, every proof module, regressions, the comparison with
ethos and regeneration. The trimmed `Cpc` was generated and not built.

The change, in the `all_targets` branch of `run_lean` in
`tools/eoc/driver.py`, between `model_smt` and `parse_file`:

```python
programs = re.findall(r'\(program (\$eo_prog_\S+)', final_defs.read_text())
self.trim_defs(self.binary_path_arg(final_defs),
               sorted(set(programs)) + ["$eo_nil", "$eo_typeof"], trimmed)
```

**Why it matters.** This is what is left of the overhead that item 1 was about.
It is also the part a newcomer reads, since `Logos.lean` is the checker.

## 11. Let an excluded feature win over `:keep`

**The ask:** under `(define-feature datatypes :exclude)`, treat a `:keep` on an
entry over datatypes as absent, instead of as an error.

**Evidence.** Logos's `smt.eos` marks 26 programs over datatypes `:keep`,
because its proofs name them. Handing that file to a calculus that excludes
datatypes stops the compiler:

```
The semantics of Datatype needs $smtx_datatype_decl_bounded, but the semantics
says the calculus has no datatypes, with (define-feature datatypes :exclude)
```

The two files answer different questions. `smt.eos` is the same for every
calculus and says what its proofs want kept. The calculus's `.eos` says what
the calculus has. As it stands one `smt.eos` cannot serve both kinds of
calculus, so the generator edits the project's copy, after which it is no
longer Logos's file and the profile can only report it as the project's own.

Removing the 26 marks changes nothing for a calculus that has datatypes: the
Lean of `Hello`, `Scoped`, `Cpc` and `CpcMini` is identical with and without
them. So Logos could also drop them, which would settle this for now without
settling the question for the next `smt.eos`.

## 12. Say what was emitted

**The ask:** write down, next to the generated Lean, which types, features and
operator arities it has. A short JSON or text file would do.

**Evidence.** `install/install-<calc>.sh` finds out by matching Lean text:
`inductive DatatypeDecl` for datatypes, `UserOp<n>` for arities, the arms of
`__eo_cmd_step_pop_proven` for scopes, calls of `__eo_mk_premise_list` for
premise lists. Each is a guess about how eoc writes Lean, and two have been
wrong before: the datatype check could only answer *yes*, and the indexed
operator check had to change when the placeholder constructor went. #325 makes
the output vary in more ways, so there is more to ask. The compiler already
computes the answer, and `REACHED` in `regress.py` is a list of this kind.

## Cross-reference

Logos's [`docs/modularity.md`](https://github.com/cvc5/logos/blob/main/docs/modularity.md) reaches compatible conclusions from that side,
and its TODO 8 asked for a signature-contract check. Eudaimonia implements that
in `install/install-<calc>.sh`, including the two seams that document records as
unchecked — the nil attribute and the translation of `and` — both of which turn
out to be greppable in emitted Lean. Item 3 above is the request to move that
check upstream, where it belongs.
