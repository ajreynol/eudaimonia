# Maintaining this repository

**If you are a person maintaining Eudaimonia — possibly by directing an agent —
this is where to start.** What this repository is responsible for, the one
command that says whether it is healthy, and the four things an agent may
prepare and may not do. Everything a *user* needs is on
[`../README.md`](../README.md) and none of it is repeated here.

## What this repository is responsible for

The **calculus template**: the Logos arrangement with the calculus taken out,
and the generator that renders it. Bring a Eunoia signature and a semantics, get
a Lake project with a checker, its proofs, its regression suite and its
documentation.

The implementation, defaults, templates and example specifications are in
[`new_checker/`](../new_checker/README.md). The three commands in `scripts/`
launch the corresponding scripts there. Shared documentation stays in `docs/`,
regression checks in `tests/`, and child projects in `tools/`.

Noesis began as a child project here and moved to its own repository on
2026-12-13. [Noesis repository](https://github.com/ajreynol/noesis) ·
[Final in-tree snapshot](https://github.com/ajreynol/eudaimonia/tree/7912f91a8efe50da93bba69ee048ff1323700b0b/tools/noesis)

**Not the checkers it writes.** A checker you mean to develop belongs in a
repository of its own; `new_checker/checkers/` here is scratch space and git ignores it.

**Not the compiler.** `ethos-eoc` is cvc5's, and what this repository wants from
it is a ranked list in [`eoc-requests.md`](eoc-requests.md) rather than a patch.

**How it builds: ambitious in functionality, unambitious in implementation**,
with the implementation limits counted rather than preferred. The reason is the
failure mode rather than a taste for small things: a tool goes wrong by
absorbing judgement into code, where nobody can argue with it, and one that has
done so looks better rather than worse. The dumber implementation is the one
whose errors are visible. [`tools/workflow-launcher/docs/ai-workflows.md`](../tools/workflow-launcher/docs/ai-workflows.md)
records the worked cases that produced the rule.

## Where to look first

| you want to | read |
| --- | --- |
| know what a run produces, option by option | [`generated-checker.md`](generated-checker.md) |
| know what a generated checker still cannot do | [`limitations.md`](limitations.md) |
| know what is planned, against the Logos file each item corresponds to | [`../TODO.md`](../TODO.md) |
| know what is wanted from the Eunoia compiler | [`eoc-requests.md`](eoc-requests.md) |
| see what the other tools have said to us | [`discussion.md`](discussion.md) |

## The one command

```bash
scripts/run-ci.sh
```

The repository launcher first runs `tests/test_layout.py`, which checks the
standalone tool and launchers without downloading or building dependencies.
Run those checks alone with `python3 -m unittest discover -s tests -p 'test_*.py'`.

It generates a checker for seven option configurations, installs each calculus,
and then runs **that project's own CI** — so what is tested is what a user gets
rather than a script written to pass. It is what GitHub runs on every push and
it takes a couple of minutes. Nothing else here substitutes for it.

`scripts/run-ci.sh --list` prints the configurations, `--keep` leaves the
generated checkers behind to look at, and `-q` reduces it to the verdicts.

The policy check is not in that suite, because it runs from a checkout of
somebody else's tree rather than from this one:

```bash
python3 <a-checkout-of-anoieu>/scripts/policy_check.py --policy-version 1 --root .
```

On a push it is [`../.github/workflows/anoieu.yml`](../.github/workflows/anoieu.yml)
that runs it, through anoieu's shared workflow at policy contract 1.

**One thing that check cannot see, and nothing else does either.** It resolves
every committed path and every anchor in this tree and **skips every `http`
target**, which its own *not checked* list says in those words. So a link into
another repository in this ecosystem is the one link nothing checks from either
end: their build does not see our links, and ours cannot see their paths. When
a page here cites another tree, pin it to a commit or expect to repair it by
hand. Asked about it, kanon undertook on **2026-09-18** that a notice
announcing a move will name the paths, old and new, and published the table for
the move that prompted the question; anoieu published one for theirs the day
after. That is what makes the repair cheap rather than invisible, and it is the
only warning this repository is going to get.

## Moving the compiler pin

`new_checker/bump-eoc.sh --commit SHA` moves the Ethos pin. Three other things
may have to move with it, and the suite above says whether they do:

1. **`new_checker/defs/smt.eos`.** The compiler changes the `.eos` format and
   the names its templates define. If the snapshot no longer compiles, take the
   one Logos carries for that commit, from Logos `main` or from the request that
   moves Logos there, and record which in `new_checker/examples/cpc/README.md`.
   The digest in `new-checker.sh` and in the installer template goes with it.
2. **The proofs that ship proven**, `Proofs/{StaticTyping,TypeDefaults,TypeDefaultArms}.lean`.
   They are about the model the compiler writes. CI builds them for the small
   examples and for CPC, which has every theory.
3. **The rewriting of generated Lean in the installer**, `normalize_dispatcher`
   and `drop_empty_mutual`. Each works around something
   [`eoc-requests.md`](eoc-requests.md) asks the compiler to fix, and goes when
   it does.

Compare the Lean generated for CPC before and after. If it is identical, nothing
proven about CPC's model has moved.

## What only a person does

An agent may prepare every one of these and may take none of them.

**Move to a new `anoieu` contract version.** The last section is the whole of it.

**Carry anything to another repository.** A reply, a finding, a topic — the
discussion file is a wire only in the sense that a person reads it and walks it
over. Nothing here sends anything, and [`discussion.md`](discussion.md) carries
the gate that says so.

**Start or end a child project.** `tools/X/` is a claim on attention and a name
in a shared namespace. The shared policy reserves both ends of one to a person;
everything *inside* an existing child may be written by whoever is doing the
work.

**Decide this repository's standing.** Whether it holds a role, whether its work
is worth publishing, whether a child has earned its keep. An agent asked
*should you hold X* will find the case for X, because finding it is what it was
asked to do.

Where the last of those stands today, so that an agent asked does not have to
reconstruct it: **the publishing stance is *not yet*, with no disagreement
recorded.** The ecosystem's register of what is worth a paper says *not yet*
for this repository and names what would change it — a second calculus, from
somebody who did not write the template. That is the right condition and it is
not met: every calculus a checker has been generated for here was chosen or
written by somebody who already knew the shape it had to fit — CPC, a cut-down
CPC, and two starter signatures written here to exercise particular paths. A
template with one instance is a design, and the paper's claim about generality
would be a prediction made by the people who made the prediction. There is no
`report/` and there should not be one yet. Each child project states its own
stance in its own README, and all of them are `no` or `not yet`.

## The `anoieu` contract

[`../.github/workflows/anoieu.yml`](../.github/workflows/anoieu.yml) calls
anoieu's shared policy workflow at `main` with `policy-version: '1'` — the
**contract** form, as logos and most other members use — rather than pinning a
checker commit.

**Decided by the maintainer on 2026-12-06**, replacing the pin `dc2c613`
(2026-08-31), which predated the contract and was flagged by kanon's
2026-12-05 report card. Before the switch, anoieu's contract-1 checker reported
**0 failures** on this tree.

What the form means for a red build: the obligations cannot change without a new
contract number, which would be a commit here, but the implementation can, so a
check can go red with nothing committed in this tree. Read the failing check's
message against [kanon's policy page](https://github.com/ajreynol/kanon/blob/main/docs/policy.md)
before assuming the tree regressed. Moving to a later contract version is a
person's decision, as the pin was.
