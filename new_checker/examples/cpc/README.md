# CPC — an example checker specification

A snapshot of the specification that [Logos](https://github.com/cvc5/logos)
compiles: the Cooperating Proof Calculus, the calculus cvc5 emits proofs in.

It is here as a **worked example of the three files a checker is specified by**,
so that the generator has something real to be pointed at. Nothing in the
framework depends on it, and it is not the default: `new_checker/config.sh` generates a
stubbed project under placeholder names.

## The three files

A checker specification is a signature and the two semantics it is read
against. The generator picks the first two up from this directory; the third,
`smt.eos`, is shared by every specification here and kept once, as
[`../../defs/smt.eos`](../../defs/smt.eos), which the generator uses by default:

```bash
new_checker/new-checker.sh --checker Logos --calculus Cpc --spec new_checker/examples/cpc
```

| file       | what it is                                                       |
| ---------- | ---------------------------------------------------------------- |
| `Cpc.eo`   | the **Eunoia signature**: the sorts, operators and proof rules of the calculus |
| `Cpc.eos`  | the **semantics of that signature**: what each of its symbols means, as a transformation into the deep embedding of SMT-LIB |
| `../../defs/smt.eos` | the **SMT-LIB semantics** `Cpc.eos` is written against: what each SMT-LIB symbol means to a model |

The split between the last two is the point of the arrangement. `smt.eos` is
the target and is the same for every calculus — it is what a model of any input
means. `Cpc.eos` is particular to this calculus and says only how its symbols
land in that target. A new calculus over ordinary SMT-LIB therefore replaces
`Cpc.eo` and `Cpc.eos` and keeps `smt.eos`; extending SMT-LIB itself is what
changes the third.

## Provenance

All three are copied verbatim from cvc5/logos, the first two at
[`c88e4c2d16e9e5da9c5a234552a259092a669219`](https://github.com/cvc5/logos/tree/c88e4c2d16e9e5da9c5a234552a259092a669219):

| file | Logos source | at |
| --- | --- | --- |
| `Cpc.eo` | `install/defs/Cpc.cached.eo` (631 rule declarations) | `c88e4c2d` |
| `Cpc.eos` | `install/defs/Cpc.eos` | `c88e4c2d` |
| `../../defs/smt.eos` | `install/defs/smt.eos` | `03240ccd`, merged [Logos #566](https://github.com/cvc5/logos/pull/566) |

The pinned compiler requires the newer `smt.eos`. The snapshot first came
from the pull request head, `d94e2fd4`. On 2026-12-13 it matched the file at
merge commit `03240ccd` byte for byte. The upstream sources for the adapted
type-default proof templates also have identical Git blobs at both revisions.
CPC's generated Lean was byte-identical across the Ethos update.

The cached signature is flat because Logos records its include closure that
way. The generator also accepts ordinary include trees and preserves their
layout. Both semantics are now maintained in Logos. They are compatible with
the pinned Ethos compiler `e13c7a42f7a380a074f47eba6ddfc10f8b92644b` and
Lean 4.36.0. When advancing the Logos baseline, review the snapshots and proof
templates together and run the generator suite.

The applied-sort regression used to expect `incomplete`; current translation
supports that sort application, so it now expects `correct`.

The compiler emits 630 rule files: `trust` is omitted by the compiler, as in
Logos. `beta-reduce` is no longer in the signature (Logos #535).
