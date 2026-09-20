# Limitations

What a generated checker does not yet do, and why. Measured rather than
guessed: `scripts/run-ci.sh` generates a checker for each option configuration
and runs that project's own CI, so what is here is what that suite cannot make
pass.

Smaller known rough edges live in [TODO.md](../TODO.md#7b-rough-edges).

## Nothing is proven yet

A generated checker ships **compiling**, not proven. Every module builds; the
outstanding work is `sorry`, and `scripts/rule-status.sh` and
`scripts/run-ci.sh hygiene` report it. A verdict of `correct` means *the checks
passed*, not *this has been proven*.

Two files are **stubs** — they compile, have no `sorry` of their own, and are
nonetheless placeholders:

| file | what it stubs |
| ---- | ------------- |
| `Proofs/RuleSupport/Support.lean` | the **seven** names every rule statement is written against, and one internal helper the unprovable obligation is built from |
| `Proofs/CheckerCore.lean` | the **sixteen** the generated dispatcher is written against, and two more the file needs for itself |

Both counts are measured rather than asserted: they are the names each stub
defines that the compiler's own output then refers to.

Both follow the same discipline. The **hypotheses** a proof is *given* are
defined for real, so no statement is vacuously true. The **obligations** it must
*establish* are empty propositions, so nothing closes them by accident: a rule
can only be discharged with `sorry`, and the dispatcher cannot come out looking
proven while resting on nothing. Defining the obligations as `True` instead
would let a checker report 591 rules proven having proven nothing.

`CheckerCore.lean` goes one step further and is worth understanding before
starting on it: its invariants are `True`, which keeps the dispatcher's
hypotheses satisfiable but means several of its bridge lemmas are not merely
unproven but **false as stated**. `premiseTermList_has_bool_type` says every
premise is well-typed, and nothing currently guarantees that. Read them as the
specification of what the invariants will have to deliver once they have
content. Giving them content is the first thing to do in that file.

## The rule dispatcher is excluded from `modules`

`Proofs/RuleLemmas.lean` is the one module the generated `modules` CI group does
not build, and the reason is now a single upstream codegen bug rather than
anything missing in the template.

The compiler emits a catch-all branch in its `cases` over the rule enum:

```lean
  cases r with
  | contra => ...
  -- Every rule unsupported by plain `step` reduces definitionally to `Stuck`.
  | _ =>
      exact False.elim (hProg rfl)
```

It emits that branch unconditionally. When every rule of the calculus is a plain
`step` rule, the enum is already exhausted and Lean rejects the wildcard —
`Wildcard alternative is not needed`. It is an error rather than a lint, so
there is no option that suppresses it.

So the dispatcher compiles for a calculus with at least one rule the plain
`step` path does not handle, and fails for one whose rules are all plain `step`
rules. Since a starter calculus is usually the latter, the exclusion stays until
the branch is emitted conditionally.

**This is not the checker layer being missing.** `Proofs/CheckerCore.lean`
supplies all sixteen names the dispatcher needs, and where the wildcard is
legitimate the whole chain builds — dispatcher, `Proofs/Checker.lean`, and
`ApiCorrect`. The framework CI verifies exactly that on the `Scoped`
configuration every run, so the layer cannot silently rot.

Emitting the branch conditionally is a small, local change, filed with the rest
in [eoc-requests.md](eoc-requests.md).

## Seeding the checker layer is still worth doing

`CheckerCore.lean` is a stub, and the interface it fills is fixed by the
compiler rather than by your calculus — sixteen names, and a calculus without
`step_pop` rules needs a subset of the same set. The compiler generates a file
that *uses* that vocabulary while generating nothing that *defines* it.

In Logos the corresponding file is 1,120 lines, and `Proofs/Checker.lean` — the
soundness proof it feeds, 901 lines — is the same in the 591-rule package and
the 5-rule one apart from the two import lines that name the package. Re-read at
`c8165b2a`, 2026-09-20. Neither is calculus-specific. Seeding them is
[item 5](eoc-requests.md) of the wish list and the top priority there: it is the
one item that removes work rather than overhead.

## `--no-parser` records a choice a generated checker cannot yet take

The profile entry is real and the install flag is real; what is missing is a
checker that can do without a parser. `Api.lean`'s `check_proof` calls
`parseProof` unconditionally, and only the parser configuration the compiler
generates defines it — so honouring `parser=no` on an install gives
`Unknown identifier 'parseProof'`. `Main.lean` and the parse-hypothesis theorems
in `ApiChecks.lean` and `ApiCorrect.lean` sit on the same path.

**So a plain `install/install-<calc>.sh` installs a parser whatever the profile
records**, which is what makes such a checker build, and it prints a note saying
it has done so rather than leaving it to be discovered. **CI's `Renamed`
configuration is therefore a test of the generator's option and not of a checker
without a parser** — worth knowing before that row is read as coverage.

What would close it is a decision rather than a patch: a checker driven
programmatically owes no `check_proof`, so the option should render an API
without one — a second shape for four files that currently ship proven, and a
smaller theorem for a checker that takes it. That is
[TODO.md](../TODO.md#7b-rough-edges)'s to carry and a person's to settle.

## The compiler is pinned to one commit, and taking a newer one is a judgement

`ETHOS_VERSION` is `8dc85c4`, which is the `ethos-0.2.4` tag on cvc5/ethos.
**The pin follows `main`**, because that is where a released commit carrying
`--calc-name` and `--smt-semantics` is — the two options that make the calculus
name and the SMT-LIB semantics the user's to choose rather than the compiler's.

**`main` has since moved and the pin has not**, read on 2026-09-20: two commits
ahead at `04a9b4d4`, and the whole of what changed in
`tools/eoc/semantics/smt.eos` is one comment line repointing a reference to a
document that moved. That is a fact about the delta rather than a
recommendation — `driver.py` and `sem_compile.py` moved too, so what the
compiler generates may have moved with them, and the paragraph below is why
nothing here advances the pin on its own.

The commit is not the whole pin. `install/defs/smt.eos` is a snapshot of that
commit's semantics, and the format is still changing, so the two move together —
`scripts/bump-eoc.sh` advances both, and `.github/workflows/smt-drift.yml` runs
weekly and says when the compiler has moved ahead.

Keeping the pin current is deliberately manual. Taking an update can invalidate
what is shipped proven, and that wants judgement rather than a bot.
