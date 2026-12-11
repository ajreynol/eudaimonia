# new_checker

The checker generator's implementation and inputs live in this directory.
For the signature contract, requirements and full usage, start at the
[repository front page](../README.md#usage).

From this directory:

```bash
./new-checker.sh --checker Demo --calculus Hello --spec examples/hello
./new-checker.sh --help
./run-ci.sh
```

`defs/smt.eos` is the SMT-LIB semantics every run gets unless told otherwise:
one snapshot of Logos's, shared by all the examples. A project without datatypes
gets a copy that differs in its `:keep` marks. `config.sh` supplies defaults; command-line options override them. `templates/`
holds the generated files and `examples/` holds worked specifications and their
regression proofs. Output defaults to `checkers/` beside this file and is ignored
by git. Relative input paths and `--out` are resolved from the caller's working
directory. The tool can run from any working directory or as a standalone copy
of `new_checker/`.

A template may hold lines for a calculus with datatypes and others for one
without, between marks that `render` in `new-checker.sh` resolves:

```
-- $begin datatypes
...kept unless the semantics excludes datatypes...
-- $else datatypes
...kept when it does...
-- $end datatypes
```

The `$else` part is optional. Prefer text that holds either way, and use the
marks where a proof has to name a datatype constructor.

`bump-eoc.sh` advances the compiler pin while preserving the Logos semantics.
Use `--refresh-smt` explicitly to try the compiler's SMT fixture. The pin cannot
always move alone: when the compiler changes the `.eos` format or removes names
from its templates, take the `smt.eos` that Logos carries for that commit, and
the type-default proofs with it.
The repository's `scripts/` commands are launchers for these three scripts.

Generated projects use CPC's checker invariants and rule contract by default.
Use `--no-cpc-invariants` for custom contract stubs. Inside a generated project,
`scripts/setup.sh` installs the compiler and signature and builds the executable;
`scripts/setup.sh --proofs` also prepares and builds the verification scaffold.
