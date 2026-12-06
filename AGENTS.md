# Eudaimonia — for agents

This repository **generates** verified SMT proof checkers. Work on a checker
happens in the project it generates, not here. Find out which of two jobs you
have been given, because they have different rules.

## 1. "Make me a checker" — use the generator, do not edit this repository

The user wants a checker for a calculus, theirs or CPC. Run the generator once,
then work in what it writes.

```bash
# Into a repository the user has already created (only .git and a licence in it):
new_checker/new-checker.sh --checker MyChecker --calculus MyCalc \
    --signature path/to/MyCalc.eo --semantics path/to/MyCalc.eos --into path/to/repo

# No signature yet: a working one-rule starter to change, rather than blanks
new_checker/new-checker.sh --checker MyChecker --calculus MyCalc --dummy-rule --into path/to/repo

# Or a new directory: writes path/to/parent/MyChecker
new_checker/new-checker.sh ... --out path/to/parent
```

Both names must be upper camel case Lean identifiers. `--help` lists every
option. Then:

```bash
cd path/to/repo
scripts/setup.sh          # several minutes the first time: builds the Eunoia compiler
test/regress/run.sh
```

From here **follow the generated project's own `AGENTS.md`.** Do not commit for
the user unless asked. The generator prints the command to use.

- Do not edit `new_checker/templates/` to make one checker work. A fix the
  template needs is a change to this repository and is reported to the user as
  one.
- Never use `--clobber` on a directory the user has worked in. It deletes it.
- The signature must meet the contract in [README.md](README.md#the-signature-contract).
  `install/install-<calc>.sh` checks it and says what is missing.
- If the user only wants to know whether proofs check against their rules,
  ethos does that with no Lean: run `install/get-eo-compiler.sh` in the
  generated project, then `scripts/check-with-ethos.sh`. It does **not** show
  the rules are sound.

## 2. "Work on Eudaimonia" — maintaining the generator

Start at [docs/maintenance.md](docs/maintenance.md): what this repository is
responsible for, the one command that says whether it is healthy
(`scripts/run-ci.sh`; `python3 -m unittest discover -s tests -p 'test_*.py'` for
the quick offline part), and the decisions an agent may prepare but not take.
`tools/` holds child projects with their own charters. Read a child's README
before changing anything in it.
