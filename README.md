# Eudaimonia

The **Eudaimonia build framework**: a framework for building verified proof
checkers for SMT, in the shape of
[Logos](https://github.com/cvc5/logos).

**Start with [new_checker/](new_checker/README.md)** to generate a checker.
Its configuration, templates, examples and implementation live together there.

**[Browse the public reports](https://ajreynol.github.io/eudaimonia/)** —
Euthyna's interactive graphics of Logos rule and proof size, with dated links
and downloadable data. [Explore the latest rule scatter](https://ajreynol.github.io/eudaimonia/euthyna/)
or read [how the reports are published](tools/euthyna/docs/publishing.md).

## The name

*Eudaimonia* (Greek εὐδαιμονία, from *eu-* "good" and *daimōn* "spirit") is
Aristotle's word for the highest human good: not pleasure or good fortune, but
**flourishing** — living well by fulfilling one's characteristic activity
excellently. It is the end that other ends are pursued for the sake of, and it
is reached through the exercise of reason, which for Aristotle is what the
activity characteristic of a human being consists in.

The name follows Logos, whose own name is the Greek λόγος: reason, and the
account one gives of a thing.

## What this is

Logos is a proof checker for one calculus: CPC, the calculus cvc5 emits proofs
in. Its soundness is proven in Lean against a formal semantics of SMT-LIB.

Eudaimonia is that arrangement with the calculus taken out. It generates a
checker for whatever calculus you name, so the signature and the semantics are
yours to supply rather than fixed in advance. Three things are yours to choose:

- the **checker**, which is the Lake project — its directory, its package and
  its executable,
- the **calculus** it checks proofs in, which is the Lean library inside it,
- the **Eunoia signature** (`.eo`) defining that calculus, and the
  **semantics** (`.eos`) saying what its symbols mean.

The two names are separate because a checker is a checker *of* a calculus, and
the layout a run generates is `<checker>/<calculus>/` for that reason.

Logos is the reference this is modeled on and nothing more: it is not what a
run generates, and no part of it is vendored here. The default names in
`new_checker/config.sh` are placeholders — `MyChecker` and `MyCalculus` — chosen
so that a generated project is never mistaken for an existing checker.

## What a calculus must provide

The template generalizes *the calculus*, not the proof format. A signature it
can generate a checker for has to meet the framework where it stands, in two
ways.

### The signature contract

**A proof is never read through your operators.** Assumptions reach the checker
as a list and commands as a command list, both structural, so nothing about how
a signature spells its symbols can change how a run behaves. The contract is
about *stating* what a run establishes, not about performing it, and it comes
down to one operator — named as a constructor of the `UserOp` enum the signature
compiles to.

**Always required:**

| requirement | why |
| ----------- | --- |
| a binary operator **`and`** | The conclusion is that the *conjunction* of a proof's assumptions is unsatisfiable. `argListAssumes` folds the input list into that conjunction, and the checker layer folds its proof stack the same way. Nothing on the path from file text to verdict names it. |
| **`and` sent to `SmtTerm.and`** by the semantics | A signature that declared `and` and translated it elsewhere would still compile and still check proofs, and the conclusion would be about the wrong formula. Nothing downstream re-checks this seam. |
| the Bool literals **`true`** / **`false`** | `false` is the refutation target — the checker's test is "has `false` been proven" — and `true` is what an empty assumption list stands for. Both are Eunoia builtins, so no signature has to declare them. |

**Required only if rules gather `:list` premises with `and`:**

| requirement | why |
| ----------- | --- |
| `and` declared **`:right-assoc-nil true`** | Such a rule builds its premise list through `__eo_nil`, and the arm returning `true` for `and` exists only because of the attribute. Without it those rules go `Stuck`. |

This second one is *not* a core requirement. With a plain binary `and` the input
list, the refutation test and the SMT translation are byte-identical; what
changes is that the parser stops accepting n-ary `(and a b c)`, which is surface
syntax. A calculus with no `:list`-premise rules needs no nil, and
`new_checker/examples/hello` is one.

`install/install-<calc>.sh` checks all of this against the compiler's output
before installing anything — the name an operator compiles to need not be its
spelling, and the attribute is only visible in what it generates. The
conditional requirement is checked conditionally: it fails only when the
compiled core gathers premises with `and` and no nil exists for it.

### The calculus profile

Distinct from the contract: the contract is what a signature *must* satisfy,
while these are facts about the calculus that describe what a checker needs,
must prove, and can inherit. Each is a flag of `new_checker/new-checker.sh`,
recorded in the generated `install/defs/profile.conf`, and re-checked at install
time where the compiled output can settle it.

**These flags describe the calculus; they do not configure it.** What a checker
contains is decided by the signature and by the compiler. `--no-parser` is the
one that changes what is installed.

| question | flag | kind |
| -------- | ---- | ---- |
| Do rules discharge assumptions (`scope`, compiling to step-pop)? | `--[no-]scopes` | **derived** — the step-pop dispatch arms are emitted per rule |
| Do rules gather `:list` premises? | `--[no-]list-premises` | **derived** — the premise-list calls are emitted per rule, and the nil either exists or does not |
| How many indices do operators take, at most? | `--indexed-ops N` | **derived** — the compiler emits `UserOp<n>` only for an arity the calculus uses, so the highest one present is the answer |
| Is `smt.eos` Logos's SMT-LIB semantics, unmodified? | computed | **derived** — by digest |
| Should the generated parser be installed? | `--[no-]parser` | **declared**, and the only one that is a choice rather than a fact. Nothing emitted says whether a parser *should* exist, so there is nothing to check it against |
| Does the calculus have algebraic datatypes? | `--[no-]datatypes` | **declared** — the machinery is emitted for every signature, so nothing distinguishes the answers |
| Are any rules binder-sensitive? | `--[no-]binders` | **declared** — likewise unconditional, and a binder in the signature does not imply a rule reasoning under one |
| Does the semantics lean on a total order on values? | `--[no-]value-ordering` | **declared** — the same `SmtValueOrder` is emitted either way |

**Derived** answers are checked against the compiled signature and any
disagreement is reported. **Declared** ones are taken on trust, because the
machinery they name is emitted unconditionally — a calculus with the feature and
one without compile to the same thing, so claiming to verify them would be
checking something that can only answer one way. `--[no-]parser` is declared for
a different reason: it is not a fact about the calculus at all but the one
choice in the file, so there is nothing it could be checked against.

Making those conditional is compiler work, set out in
**[docs/eoc-requests.md](docs/eoc-requests.md)**.

### The proof format is fixed

Only the calculus varies. Every checker this generates:

- is a **Eunoia** signature: rules are Eunoia rules, with side conditions as
  Eunoia programs and computed premises. A rule shape Eunoia cannot express is
  out of scope.
- accepts **Ethos s-expression proofs** — `assume`, `step :rule :premises`,
  `declare-const`. Which rules exist is yours; the shape of a proof is not.
  Alethe, DRAT/LRAT or any non-Eunoia certificate needs a different front end.
- is verified against **SMT-LIB model semantics**. A calculus over something
  that is not SMT-LIB needs a replacement `smt.eos`, which is the hardest part
  of the specification rather than a flag.
- uses a **deep embedding with untyped rules**: one `Term` type, rules as
  syntactic manipulations. The calculus is not typed at the Lean level.
- answers one question: **is this a refutation?** `correct` means the
  assumptions are unsatisfiable. Not equivalence, not model finding.
- keeps an **unverified parser** in the trusted base, deliberately, and does not
  check the proof against an original input problem.
- takes the producer's word for **which signature the proof was written
  against**. A proof file names rules and does not identify the signature they
  come from, and nothing here checks that it is the signature the checker was
  generated from. Same rule name, different rule text, and the proof checks —
  against *our* rule, and the verdict is about our rule. Keeping the two
  together is the producer's obligation; the seam this repository does police is
  the one below it, where `regeneration` requires the package to come back
  byte-for-byte from the signature it was installed from.

If your calculus is a Eunoia signature over SMT-LIB, this is the right tool. If
it is not, the honest answer is that it is not.

## Requirements

| | |
| --- | --- |
| **Lean** | via [elan](https://github.com/leanprover/elan), which installs the toolchain `lean-toolchain` pins. Nothing else needs Lean installed globally |
| **A C++17 compiler and cmake ≥ 3.12** | the Eunoia compiler is built from source |
| **GMP development headers** | `libgmp-dev` on Debian and Ubuntu, `gmp` on Homebrew |
| **python3, git, tar** | and either `curl` or `wget` |

`install/get-eo-compiler.sh` checks for these before it builds anything and
names what is missing; `scripts/build.sh` checks for `lake`.

### Platforms

| | |
| --- | --- |
| **Linux** | what CI runs on every push — six configurations, each built and checked |
| **macOS** | a generate-install-build-check smoke test runs on `macos-latest` alongside it |
| **Windows** | not supported directly. WSL behaves as Linux |

Both are covered by CI rather than assumed. The scripts avoid the usual
divergences deliberately — no bash 4 features, so Apple's bash 3.2 is fine;
`sed -i.bak` rather than GNU's `sed -i`; `nproc` with a `sysctl` fallback; and
an md5 helper that takes `md5sum`, `md5` or `openssl` depending on which exists.

## Usage

Edit `new_checker/config.sh`, then generate:

```bash
new_checker/new-checker.sh
```

Or give the settings on the command line, which override that file:

```bash
new_checker/new-checker.sh --checker Demo --calculus Lra \
  --signature ~/sigs/Lra.eo --semantics ~/sigs/Lra.eos
```

A specification is three files, and `--spec` names them at once by convention
(`<Calculus>.eo`, `<Calculus>.eos`, `smt.eos`). A signature may be a tree of
`(include ...)`s laid out however its author chose; the whole closure is copied
in, structure intact. `new_checker/examples/cpc` is a worked specification — a
snapshot of what Logos compiles — so the generator can be pointed at something
real:

```bash
new_checker/new-checker.sh --checker Demo --calculus Cpc --spec new_checker/examples/cpc
```

`new_checker/new-checker.sh --help` lists the rest. Then build what it wrote:

```bash
cd new_checker/checkers/Demo && lake build
```

### Starting a new calculus

```bash
new_checker/new-checker.sh --checker Demo --calculus Logic --dummy-rule
cd new_checker/checkers/Demo
install/get-eo-compiler.sh
install/install-logic.sh
scripts/build.sh
test/regress/run.sh
```

`--dummy-rule` writes a **working** starter instead of a commented stub: a
signature with one rule (`contra` — from a formula and its negation, derive
`false`), its semantics, and five regression proofs covering every verdict. The
result builds in about 12 seconds and passes its own tests, so a new calculus
begins by *changing something that works* rather than filling in blanks.

`new_checker/examples/hello` is the same thing as a specification directory, if
you would rather start from `--spec`.

### Where a run writes, and what else you can ask for

`--out` decides where a checker is written; the default is
`new_checker/checkers/` here, which is not kept in git. A checker you mean to
develop belongs in a repository of its own. `--hygiene-ci` decides whether CI
rejects `sorry` from day one.

[Anatomy of a generated checker](docs/generated-checker.md) has the full option
table, what each one produces, and what regenerating over an existing checker
does and refuses to do.

## The Eunoia compiler

Turning a signature into Lean needs `ethos-eoc`, built from
[cvc5/ethos](https://github.com/cvc5/ethos). **It lives in the generated
checker, not here** — a checker owns the compiler that regenerates it, so it
stays self-contained:

```bash
cd new_checker/checkers/<Checker>
install/get-eo-compiler.sh      # once
install/install-<calc>.sh       # signature -> Lean
```

It lands in that project's `install/deps/`, which is not kept in git, and
records its paths in `install/deps/eoc-env.sh`.

A generated checker is **pinned**: `DEV_MODE=0`, and `ETHOS_VERSION` names the
commit. Two runs a month apart build the same compiler, and a checker can be
regenerated identically later.

The Eunoia compiler is developed on the **`ethosEoc3`** branch of cvc5/ethos
and reaches **`main`** as squashed releases. **The pin follows `main`**, and
what it needs of a commit there is two options `driver.py` has to carry:

| option | what building without it would give up |
| ------ | -------------------------------------- |
| `--calc-name` | the calculus name becomes the user's to choose, instead of being derived from the signature's file name |
| `--smt-semantics` | the SMT-LIB semantics is the user's to supply — the third of the three files a specification is |

Those two are the whole of what makes this a template rather than a checker, so
the script does not take a commit on faith: it checks whatever it fetched for
both before building, and a commit without them fails there, naming the missing
option, rather than failing later inside a compile.

### Choosing a commit

Two modes, set by `DEV_MODE` in the script and overridable per run:

```bash
install/get-eo-compiler.sh            # DEV_MODE as set in the script
install/get-eo-compiler.sh --tip      # build the branch head, resolved now
install/get-eo-compiler.sh --pinned   # build the recorded ETHOS_VERSION
```

A tip build still resolves to one concrete commit before doing anything, and
records it in `install/deps/eoc-env.sh` along with `EOC_DEV_MODE=1`. So what was
built is always *known*, even when it is not reproducible — but it is a way to
try something, not the default.

### Advancing the pin

The commit is not the whole pin. `install/defs/smt.eos` is a **snapshot** of
that commit's `tools/eoc/semantics/smt.eos`, handed back to the compiler with
`--smt-semantics` so the generated Lean does not move when the compiler does.
The Eunoia semantics format is still changing, so a snapshot taken at one commit
will not generally parse against another: the two have to move together.

`scripts/bump-eoc.sh` moves them together.

```bash
scripts/bump-eoc.sh --dry-run     # what would change
scripts/bump-eoc.sh               # advance to the head of main
scripts/bump-eoc.sh --commit <sha>
```

It rewrites `ETHOS_VERSION`, refreshes `new_checker/examples/*/smt.eos` and
`new_checker/examples/cpc/Cpc.eos` from that commit, and updates the digest the
calculus profile reports `logos-smt` from. Then run `scripts/run-ci.sh`: the
semantics moving means what the compiler generates may have moved, and anything shipped
*proven* — `ModelWf.lean`, `Proofs/{TypeDefaults,TypePredicates,Canonicity}.lean`
— is proven against the model that semantics generates.

It is modelled on `scripts/bump-eoc-version.py` in Logos, which does the same
for a single package. The difference is what each pins: Logos ships no
`smt.eos` and tracks the compiler's own, so it synchronizes `Cpc.eos` alone.

### Ethos is already there

Building the compiler also builds **ethos** itself — the reference proof checker
for Eunoia, from the same source tree.

- **It reads your signature directly.** No Lean, nothing generated, so it works
  from the first day of writing a `.eo`.
- **It gives the checker a second opinion.** `scripts/check-with-ethos.sh` asks
  both the same question, using ethos's `--require-proof-of-false`, and
  compares. `scripts/run-ci.sh` runs it as the `ethos` group.

Ethos is not verified, so agreement proves nothing. It catches a compiled
calculus that has drifted from the signature it came from.

One asymmetry the cross-check accounts for: ethos has no SMT-LIB semantics and
cannot distinguish `correct` from `incomplete`, so accepting a proof the checker
calls `incomplete` is agreement, not disagreement.

`install/get-eo-compiler.sh --no-ethos` skips building it.

## Design principles

Two commitments, and a tradeoff between them that is the user's to resolve.

### Everything ships compiling

A generated checker builds from the first command, before anything is proven.
`warningAsError` is deliberately not set on the calculus library, so a `sorry`
is a warning and a file containing one still compiles.

That makes the build a signal about *structure* rather than about progress.
A red build means something is genuinely broken; it never means "there is work
left". What is unproven is reported by `scripts/check-proof-hygiene.sh` and
`scripts/rule-status.sh`, which is where you should look.

Four kinds of file, and every one says which it is in its own header:

| | compiles? | `sorry` of its own? | you edit it? |
| --- | --- | --- | --- |
| **GENERATED** | yes | no | never — the next install overwrites it |
| **PROVEN** | yes | no | never |
| **FINISHED** | yes | no, but it depends on one | never |
| **OPEN** | yes | **yes** | **yes** — that `sorry` is the work |

`ApiCorrect.lean` is the case that makes the distinction worth having. It states
soundness about the text of a proof file and derives it from
`Proofs/Checker.lean`. It compiles, it has no `sorry` of its own, and it is
finished — you will not edit it — but it is not proven, because what it rests on
is not.

### Minimal design imposed on your checker

The template decides as little as it can about how *your* proofs are organised.

Logos is the reference, and it is tempting to copy more of it than is wise.
Where Logos has made a choice that a different checker might reasonably make
differently — what a rule must prove, how premise evidence is packaged, what
counts as an extra invariant — the template leaves the decision open rather than
shipping Logos's answer as though it were forced.

The rule of thumb: **port facts, not structure.**

- `Proofs/TypeDefaults.lean` is a *fact* about the generated model — an
  inhabited, well-formed type has a typed canonical default. It constrains
  nothing about how you write your proofs, so it is ported and proven.
- `RuleSupport/Contract.lean` in Logos defines `StepRuleProperties`: what a rule
  is obliged to establish. That is *structure*. Porting it would fix your
  checker/rule contract before you have written a rule, so
  `Proofs/RuleSupport/Support.lean` ships as a **stub** instead: the hypotheses
  a rule is *given* are defined for real, so rule statements are not vacuous;
  the obligations it must *establish* are deliberately unprovable, so rules
  compile but none can be closed except with `sorry`.

### The tradeoff

These pull against each other, and neither answer is right in general.

Porting more from Logos means less to write, and a checker whose shape you
inherited. Porting less means more to write, and a checker that is yours. A
project reproducing CPC closely wants the first; one whose calculus is genuinely
different wants the second, and would find inherited structure actively in the
way.

The template currently sits toward the second, and says so where it matters:
each `OPEN` file describes what belongs in it and what Logos put there, so
adopting Logos's answer is always available and never assumed. Where that
balance should sit is a decision for whoever is building the checker, and
changing it means changing the templates rather than working around them.

## What a run produces

A checker whose **development infrastructure is initialized**, not just a Lake
package: the compiler that regenerates it, the scripts that build and check it,
its own regression suite, and documentation about its own calculus. The shape is
Logos's.

```text
<Checker>/                 <- the generated project, standalone
  <Calculus>/                the calculus: 25 modules + one file per rule
  <Format>/                  reading the proof format   (--format-name)
  install/                   signature, semantics, and the compiler
  scripts/ docs/ test/       build, check, document, regress
  Main.lean lakefile.toml lean-toolchain README.md
```

End to end, against the CPC example — 9 signature-wide modules and 591 rule
stubs:

```bash
new_checker/new-checker.sh --checker Demo --calculus Cpc --spec new_checker/examples/cpc
cd new_checker/checkers/Demo
install/get-eo-compiler.sh
install/install-cpc.sh
scripts/build.sh
scripts/run-ci.sh
```

`run-ci.sh` passes: the package builds, every module compiles, the regression
proofs get the verdicts they should, ethos agrees with all of them, and
reinstalling from the signature reproduces the package byte-for-byte.

CPC is also where `--mini` earns its keep. 591 rules is minutes to build, which
makes developing a proof about the checker painful, so adding `--mini` to that
first command generates `CpcMini` alongside `Cpc` — the same signature cut to
the five rules in `new_checker/examples/cpc/mini-rules`, no parser, filled in by
`install/install-cpc.sh --mini`. It is an answer to CPC's size and nothing more:
no other example here asks for it, and a calculus that builds in seconds has no
use for one.

The result reports one of three verdicts, and a rejection says *where* —
`incorrect` names the command that got stuck, `incomplete` names what the
semantics does not model. What it cannot say is that any of this is **proven**:
`Proofs/Checker.lean` holds the soundness theorem and it is a `sorry`. Those are
separate axes, and `scripts/rule-status.sh` is where progress shows, not the
verdict.

## This repository

Eudaimonia itself — the generator and its templates. Not to be confused with
what a run *produces*, which is
[docs/generated-checker.md](docs/generated-checker.md).

```text
new_checker/               self-contained checker generator
  new-checker.sh              main entry point
  config.sh                   defaults for a run
  run-ci.sh                   generate every configuration and run its own CI
  bump-eoc.sh                 update the compiler pin and semantics together
  templates/                 one template per generated file
    pkg/ eunoia/               the calculus and proof-format libraries
    starter/                   the --dummy-rule specification and proofs
    install/ scripts/          installer and development commands
    docs/ ci/ test/            generated documentation, CI and tests
  examples/cpc/               CPC, as Logos compiles it
  examples/hello/             one rule, five proofs
  examples/scoped/            assumption discharge and list premises
  checkers/                   generated output, ignored by git
scripts/                   repository launchers for new_checker's commands
tests/                     generator layout and launcher regression checks
docs/                      every document, one row each in docs/README.md
  maintenance.md             where a person maintaining this repository starts
  generated-checker.md       the anatomy of what a run produces
  limitations.md             what a generated checker does not yet do, and why
  eoc-requests.md            what a template needs from the eoc compiler
  logos-experience-report.md every `sorry` a generated checker has, and what
                             the same obligation cost Logos
  discussion.md              the channel to the other tools in the ecosystem
  autarkeia.md               the state this framework is aimed at, and what
                             the word may not be used for
tools/                     child projects: each with its own charter, question
                           and stated boundaries. Most are isolated from the
                           framework and deleting one changes nothing; euthyna
                           is not — the reports linked above are its work and
                           a workflow publishes them
TODO.md                    what Logos has that a generated checker still needs
```

Templates are plain files with `@CHECKER@`, `@CALCULUS@`, `@FORMAT@`, `@EXE@`,
`@CALCLOWER@`, `@MINI@` and `@TOOLCHAIN@` substituted in. Adding a file to a
generated project means adding a template and one `render` line in the
generator.

## Status

A run produces a **working checker**, end to end: `new-checker.sh` writes the
project, `install/get-eo-compiler.sh` builds the Eunoia compiler, and
`install/install-<calc>.sh` compiles the signature into Lean over the stubs.
The result builds clean, runs, parses the Eunoia proof format, and reports one
of three verdicts. CPC — 591 rules — generates, installs, and builds.

What is not done is the correctness development: the checker layer, and the
per-rule proofs. See [What is not there](#what-is-not-there) below and
**[TODO.md](TODO.md)**, which sets it out item by item against the Logos files
each corresponds to.

### What CI guarantees

`scripts/run-ci.sh` generates a checker for **six option configurations** and,
for each, runs **that project's own `scripts/run-ci.sh`** — not a bespoke script
written to pass. What is tested is what a user gets. It then generates and
installs CPC. The whole suite is about **105 seconds**, so it runs on every push.

Each generated project's CI is five groups:

| group | what it establishes |
| ----- | ------------------- |
| `build` | the library and the executable build |
| `modules` | **every module the package ships compiles** — `sorry` and all. One exclusion: `Proofs/RuleLemmas.lean` |
| `regress` | the regression proofs get the verdicts they should — all three, plus a parse error |
| `ethos` | **the same proofs, cross-checked against ethos** — the reference Eunoia checker, an independent implementation, built from the same tree |
| `regeneration` | reinstalling from the signature reproduces the package **byte-for-byte** |

Two of those are stronger than they look. `ethos` is a differential check: a
verdict is not just what our Lean says, it is what our Lean and an independent
checker both say. `regeneration` means the package is genuinely a function of
its specification — drift between the signature and the Lean is caught rather
than accumulating.

And because `modules` compiles everything, **a red build means something is
broken, not that something is unfinished.** That is what makes the suite usable
as a signal at all: unfinished is the normal state of a checker under
development, so it cannot be what failure means.

The six configurations cover the option surface that changes what is written:
signature source, `--dummy-rule`, `--theorems none`, a theorem subset,
`--format-name` and `--no-parser` — the last of these at generation time only.
A plain install puts the parser back whatever the profile records, so the
`Renamed` configuration exercises the *option* and not a checker that has no
parser. [docs/limitations.md](docs/limitations.md) says why, and it is a defect
rather than a decision.

`--mini` is covered by CPC, which is generated and installed with it after the
six.

### What is incorporated from Logos

Logos is a verified checker for a 591-rule calculus, and the parts of it that
generalize are copied in **complete and proven**, not restated as stubs:

| | |
| --- | --- |
| `ApiChecks.lean` | each executable check tied to the theorem component it stands for |
| `Api.lean`, `Diagnostics.lean` | what the executable does with a file, and where a rejected proof broke |
| `ModelWf.lean` | what a well-formed model gives you, proven against the generated `model_wf` |
| `Proofs/Assumptions.lean` | the side conditions, and deciding them |
| `Proofs/TypeDefaults.lean`, `Proofs/TypePredicates.lean` | ported from Logos's proof-modularity work: an inhabited well-formed type has a typed canonical default, and type inhabitation and value canonicity |
| `Proofs/Canonicity.lean` | evaluating a literal gives a value in normal form |
| `Proofs/Invariants/Extra.lean` | the calculus-specific seam, `True` for a calculus that needs nothing |

**57 declarations over 1,085 lines, and not one `sorry` among them.** A
generated checker starts with that rather than with an empty file and a
description. Counted over the nine files above as the templates render them; the
only occurrences of the word are in the headers saying there are none.

The rule for what gets copied is **port facts, not structure**: a fact about the
generated model constrains nothing about how you write your proofs, so it is
ported; a *contract* — what a rule is obliged to establish — is a design
decision your calculus should own, so it is not. That is why
`Proofs/RuleSupport/Support.lean` is a stub rather than a copy of Logos's
`Contract.lean`, and why its obligations are deliberately unprovable: a stub
that could be closed by `trivial` would let 591 rules report as proven having
proven nothing.

Upstream modularity work is tracked and adopted as it lands, and pushed for
where it is missing. In Logos, `Proofs/CheckerState.lean` is **1,399 lines and
the same in the 591-rule package and the 5-rule one**, apart from the eight
import lines that name the package — re-read at `c8165b2a`, 2026-09-20. That is
precisely what makes a file inheritable by a generated checker rather than
maintained per calculus. `docs/eoc-requests.md` is the running list of where
that work still has to happen upstream, ranked.

### What is not there

A generated checker ships **compiling**, not proven: the correctness development
is the outstanding work, and `Proofs/CheckerCore.lean` and
`Proofs/RuleSupport/Support.lean` are the stubs it starts from. Both define the
hypotheses a proof is given for real, and leave what it must establish as
propositions nothing can prove by accident.

**[docs/limitations.md](docs/limitations.md)** has the detail, and
[TODO.md](TODO.md) the plan.

## How this repository is maintained

This repository is part of the **Eunoia ecosystem** and follows its shared
repository policy, `docs/policy.md`, kept by
[kanon](https://github.com/ajreynol/kanon/blob/main/docs/policy.md).

The `anoieu / policy` check here takes the **pinned** form rather than anoieu's
versioned contract: [`.github/workflows/anoieu.yml`](.github/workflows/anoieu.yml)
names a commit of `ajreynol/anoieu`, so nothing this check decides moves until a
person moves that pin. The pin predates the policy's current home and the
checker at it asks for a declaration naming anoieu, which is why both names are
above; [`docs/maintenance.md`](docs/maintenance.md) says what moving it takes.

**Eudaimonia is written by an AI agent under human supervision.** An assistant
does the work — the scripts, the templates, the Lean, the documentation and the
measurements in it — and a human directs, reviews and decides what is published.

**What the supervision does not cover.** Nobody vets the internal design, reads
the Lean line by line, or re-derives every measurement in these documents. No
finding reaches another project's issue tracker, and nothing reaches another
repository at all, without a person carrying it. Read *supervision* as *a person
is accountable for what leaves here*, not as *a person has checked each of these
sentences*.

Two more things are worth stating.

**What to trust.** Claims here are meant to be checked rather than believed, and
most carry the measurement that produced them: a line count, a diff between two
packages, a build that passed. Where something is untested it says so. Treat an
unsupported claim as a defect and report it.

**What to expect.** The design has changed direction more than once, and the
history of that lives in [TODO.md](TODO.md) and
[docs/eoc-requests.md](docs/eoc-requests.md) rather than in this file. Several
findings here came from an agent being wrong in a way that testing caught —
which is the process working, but it means the documents are a record of
reasoning, not a specification handed down.

Nothing generated by this repository is verified by virtue of being generated.
The soundness of a checker it produces rests on proofs a person still has to
write, and on the trusted base described above.
