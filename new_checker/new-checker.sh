#!/usr/bin/env bash

# Generate the Lake project for a proof checker. See --help.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="${script_dir}"
caller_dir="$(pwd)"
templates_dir="${tool_root}/templates"

usage() {
  cat <<'USAGE'
Usage: new_checker/new-checker.sh [OPTION]...

Generate the Lake project for a proof checker, as <CHECKER>/<CALCULUS>/: a
project ready for signature installation, a runtime checker, and a separate
verification project. Run scripts/setup.sh inside it after supplying a calculus.

It is written under new_checker/checkers/ by default, which is not kept
in git, so trying the generator out and working on the templates leaves nothing
behind. A checker being developed for its own sake belongs in its own
repository, which is what --out is for.

Defaults come from new_checker/config.sh, and every option below overrides what is set
there. With none of them, the settings in that file are used as they stand.

Options:
  --checker NAME        the checker: the generated directory, the Lake package,
                        and, lowercased, the executable it builds
  --calculus NAME       the calculus: the Lean library under it
  --spec DIR            a directory holding the files below, named by
                        convention: <CALCULUS>.eo, <CALCULUS>.eos and, only if
                        it differs from the default, smt.eos. A file missing
                        from it is a stub or the default, and any of the
                        options below overrides what it found
  --signature PATH      the Eunoia signature (.eo) to copy in
  --semantics PATH      the semantics of that signature (.eos) to copy in
  --smt-semantics PATH  the SMT-LIB semantics it is written against (.eos).
                        Default: new_checker/defs/smt.eos, the Logos snapshot
                        the seeded proofs are stated against
  --toolchain VERSION   the Lean toolchain the project pins
  --out DIR             where to write the project, as DIR/<CHECKER>
                        (default: new_checker/checkers/)
  --into DIR            write the project into DIR itself, which must already
                        exist: an empty directory, or a fresh repository holding
                        nothing but .git and a licence. Nothing in it is
                        deleted. Use this to fill a repository you have just
                        created. Not with --out, --force or --clobber

 The calculus profile -- high-level facts about the calculus that decide what
 the generated checker needs, what it must prove, and what it can inherit. Each
 is recorded in install/defs/profile.conf, and install-<calc>.sh re-checks the
 ones visible in compiled output. Defaults are the conservative answers.

  --[no-]scopes         rules that discharge assumptions (`scope`/step-pop)
  --[no-]list-premises  rules that gather `:list` premises
  --[no-]datatypes      algebraic datatypes. --no-datatypes also leaves them out
                        of the checker, its model and its proofs, by writing
                        (define-feature datatypes :exclude) in the semantics;
                        semantics that already say so imply it. Only right if
                        no proof will use declare-datatypes either
  --[no-]binders        binder-sensitive rules (instantiate, skolemize, ...)
  --[no-]value-ordering a semantics leaning on a total order on values
  --[no-]parser         install the generated parser configuration
  --indexed-ops N       greatest number of indices an operator takes (0-3)

 Development scaffolding -- what the generated project contains, rather than
 facts about the calculus:

  --[no-]mini           also generate <CALCULUS>Mini: the same calculus cut to
                        a few rules. For a calculus large enough that its full
                        package takes minutes to build; CPC is the one that is
  --mini-rules "A B"    the rules that reduced package keeps. Taken from
                        <spec>/mini-rules when a --spec directory has one, as
                        new_checker/examples/cpc does
  --[no-]hygiene-ci     whether CI rejects `sorry` from the first commit
  --[no-]cpc-invariants seed CPC's invariants, rule contract and checker proofs
                        (default: enabled). Disable for custom contract stubs
  --theorems LIST       which front-end theorems to include, comma-separated
                        from: translation, nonvacuity, canonicity, modelwf.
                        `all` (the default) or `none`. Checker dependencies,
                        including Semantics, StaticTyping, TypePreservation,
                        TypeDefaults, TypePredicates and Invariants/Extra,
                        are always generated
  --dummy-rule          with no signature given, write a working starter
                        instead of a commented stub: a signature with one rule,
                        its semantics, and regression proofs covering every
                        verdict. The result compiles and runs, so a new calculus
                        starts from something that works rather than nothing
  --format-name NAME    the library that reads the input proof format
                        (default: Eunoia, which is what the format is called)
  --force               regenerate an existing project directory. It is
                        deleted and written again, so this replaces the
                        scaffolding and nothing is carried across. It refuses
                        if the directory holds rule proofs or a git repository,
                        since those cannot be put back
  --clobber             delete an existing project directory whatever is in it.
                        This is how to start over, and it is not recoverable
  -h, --help            show this message

Both names are used verbatim as Lean names, so both must be upper camel case
identifiers: a letter, then letters and digits.

A signature or semantics file that is not named is written as a commented stub
to fill in, which is the expected state before a calculus has been settled on.

Examples:
  new_checker/new-checker.sh
  new_checker/new-checker.sh --checker Demo --calculus Lra
  new_checker/new-checker.sh --calculus Lra --signature ~/sigs/Lra.eo
  new_checker/new-checker.sh --checker Demo --out ~/demo
  new_checker/new-checker.sh --checker Demo --calculus Lra --dummy-rule --into ~/my-checker
  new_checker/new-checker.sh --checker Logos --calculus Cpc --spec new_checker/examples/cpc
USAGE
}

# A leading ~ in --option=VALUE is not the shell's to expand: it does that at
# the start of a word, and there the word starts with --option. So the tilde
# arrives here as a character, and every option taking a path expands it the
# way the shell would have.
expand_tilde() {
  case "$1" in
    "~") printf '%s\n' "${HOME}" ;;
    "~/"*) printf '%s\n' "${HOME}/${1#\~/}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

# config.sh holds the defaults; the options below override it, so it is read
# first and each option assigns over what it set.
CHECKER=""
CALCULUS=""
SIGNATURE=""
SEMANTICS=""
SMT_SEMANTICS=""
TOOLCHAIN=""
OUT_DIR=""
INTO_DIR=""
SPEC_DIR=""
PROFILE_SCOPES="${PROFILE_SCOPES:-yes}"
PROFILE_LIST_PREMISES="${PROFILE_LIST_PREMISES:-yes}"
PROFILE_DATATYPES="${PROFILE_DATATYPES:-yes}"
PROFILE_BINDERS="${PROFILE_BINDERS:-yes}"
PROFILE_VALUE_ORDERING="${PROFILE_VALUE_ORDERING:-yes}"
PROFILE_PARSER="${PROFILE_PARSER:-yes}"
PROFILE_INDEXED_OPS="${PROFILE_INDEXED_OPS:-3}"
MINI="${MINI:-no}"
MINI_RULES="${MINI_RULES:-}"
HYGIENE_CI="${HYGIENE_CI:-no}"
CPC_INVARIANTS="${CPC_INVARIANTS:-yes}"
FORMAT="${FORMAT:-Eunoia}"
THEOREMS="${THEOREMS:-all}"
DUMMY_RULE="${DUMMY_RULE:-no}"
# shellcheck source=config.sh
[ -f "${tool_root}/config.sh" ] && . "${tool_root}/config.sh"

FORCE=0
CLOBBER=0
DATATYPES_FLAG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --checker) CHECKER="${2:?--checker requires a value}"; shift 2 ;;
    --checker=*) CHECKER="${1#*=}"; shift ;;
    --calculus) CALCULUS="${2:?--calculus requires a value}"; shift 2 ;;
    --calculus=*) CALCULUS="${1#*=}"; shift ;;
    --signature) SIGNATURE="${2:?--signature requires a value}"; shift 2 ;;
    --signature=*) SIGNATURE="${1#*=}"; shift ;;
    --semantics) SEMANTICS="${2:?--semantics requires a value}"; shift 2 ;;
    --semantics=*) SEMANTICS="${1#*=}"; shift ;;
    --smt-semantics) SMT_SEMANTICS="${2:?--smt-semantics requires a value}"; shift 2 ;;
    --smt-semantics=*) SMT_SEMANTICS="${1#*=}"; shift ;;
    --toolchain) TOOLCHAIN="${2:?--toolchain requires a value}"; shift 2 ;;
    --toolchain=*) TOOLCHAIN="${1#*=}"; shift ;;
    --out) OUT_DIR="${2:?--out requires a value}"; shift 2 ;;
    --out=*) OUT_DIR="${1#*=}"; shift ;;
    --into) INTO_DIR="${2:?--into requires a value}"; shift 2 ;;
    --into=*) INTO_DIR="${1#*=}"; shift ;;
    --scopes) PROFILE_SCOPES=yes; shift ;;
    --no-scopes) PROFILE_SCOPES=no; shift ;;
    --list-premises) PROFILE_LIST_PREMISES=yes; shift ;;
    --no-list-premises) PROFILE_LIST_PREMISES=no; shift ;;
    --datatypes) DATATYPES_FLAG=yes; shift ;;
    --no-datatypes) DATATYPES_FLAG=no; shift ;;
    --binders) PROFILE_BINDERS=yes; shift ;;
    --no-binders) PROFILE_BINDERS=no; shift ;;
    --value-ordering) PROFILE_VALUE_ORDERING=yes; shift ;;
    --no-value-ordering) PROFILE_VALUE_ORDERING=no; shift ;;
    --indexed-ops) PROFILE_INDEXED_OPS="${2:?--indexed-ops requires a value}"; shift 2 ;;
    --indexed-ops=*) PROFILE_INDEXED_OPS="${1#*=}"; shift ;;
    --mini) MINI=yes; shift ;;
    --no-mini) MINI=no; shift ;;
    --mini-rules) MINI_RULES="${2:?--mini-rules requires a value}"; MINI=yes; shift 2 ;;
    --mini-rules=*) MINI_RULES="${1#*=}"; MINI=yes; shift ;;
    --dummy-rule) DUMMY_RULE=yes; shift ;;
    --no-dummy-rule) DUMMY_RULE=no; shift ;;
    --theorems) THEOREMS="${2:?--theorems requires a value}"; shift 2 ;;
    --theorems=*) THEOREMS="${1#*=}"; shift ;;
    --format-name) FORMAT="${2:?--format-name requires a value}"; shift 2 ;;
    --format-name=*) FORMAT="${1#*=}"; shift ;;
    --hygiene-ci) HYGIENE_CI=yes; shift ;;
    --no-hygiene-ci) HYGIENE_CI=no; shift ;;
    --cpc-invariants) CPC_INVARIANTS=yes; shift ;;
    --no-cpc-invariants) CPC_INVARIANTS=no; shift ;;
    --parser) PROFILE_PARSER=yes; shift ;;
    --no-parser) PROFILE_PARSER=no; shift ;;
    --spec) SPEC_DIR="${2:?--spec requires a value}"; shift 2 ;;
    --spec=*) SPEC_DIR="${1#*=}"; shift ;;
    --force) FORCE=1; shift ;;
    --clobber) CLOBBER=1; FORCE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unrecognized option $1" >&2; usage >&2; exit 2 ;;
  esac
done

SIGNATURE="$(expand_tilde "${SIGNATURE}")"
SEMANTICS="$(expand_tilde "${SEMANTICS}")"
SMT_SEMANTICS="$(expand_tilde "${SMT_SEMANTICS}")"
OUT_DIR="$(expand_tilde "${OUT_DIR}")"
INTO_DIR="$(expand_tilde "${INTO_DIR}")"
SPEC_DIR="$(expand_tilde "${SPEC_DIR}")"

# Both names become Lean names, and the checker also becomes a directory, so
# neither can be anything the two would not accept.
check_name() {
  local what="$1" name="$2"
  [ -n "${name}" ] || { echo "error: the ${what} name is empty. Set it in config.sh or with --${what}." >&2; exit 2; }
  [[ "${name}" =~ ^[A-Za-z][A-Za-z0-9]*$ ]] || {
    echo "error: the ${what} name '${name}' is not a Lean identifier: it must be" >&2
    echo "a letter followed by letters and digits." >&2
    exit 2
  }
}
check_name checker "${CHECKER}"
check_name calculus "${CALCULUS}"
check_name format "${FORMAT}"
if [ "${FORMAT}" = "${CALCULUS}" ] || [ "${FORMAT}" = "${CHECKER}" ]; then
  echo "error: --format-name ${FORMAT} collides with the ${CHECKER}/${CALCULUS} names." >&2
  echo "The format library and the calculus library are separate Lake targets," >&2
  echo "so they cannot share a name. Pick another." >&2
  exit 2
fi
[ -n "${TOOLCHAIN}" ] || { echo "error: no Lean toolchain. Set TOOLCHAIN in config.sh or use --toolchain." >&2; exit 2; }

# Every remaining option whose value is from a fixed set is checked *here*,
# before anything is written. A value rejected after the tree exists leaves a
# half-generated project behind, which then refuses the corrected run as
# "already exists" -- so the second run reports the first run's mess rather than
# the user's mistake.
case "${PROFILE_INDEXED_OPS}" in
  0|1|2|3) ;;
  *) echo "error: --indexed-ops must be 0, 1, 2 or 3 (eoc's ladder stops at 3)." >&2; exit 2 ;;
esac
case "${CPC_INVARIANTS}" in
  yes|no) ;;
  *) echo 'error: CPC_INVARIANTS must be yes or no.' >&2; exit 2 ;;
esac

# --theorems is `all`, `none`, or a comma-separated subset of the four names.
# An unrecognised name used to be accepted and dropped, so a typo produced a
# checker quietly missing a theorem somebody had asked for -- and `none` is a
# legitimate setting, so nothing downstream could tell the two apart.
case "${THEOREMS}" in
  all|none) ;;
  *)
    rest="${THEOREMS}"
    while [ -n "${rest}" ]; do
      case "${rest}" in
        *,*) one="${rest%%,*}"; rest="${rest#*,}" ;;
        *)   one="${rest}";     rest="" ;;
      esac
      case "${one}" in
        translation|nonvacuity|canonicity|modelwf) ;;
        all|none)
          echo "error: --theorems ${one} names all four or none of them, so it" >&2
          echo "cannot sit in a list. Pass --theorems ${one} on its own." >&2
          exit 2 ;;
        "")
          echo "error: --theorems '${THEOREMS}' has an empty entry." >&2; exit 2 ;;
        *)
          echo "error: --theorems does not know '${one}'. The names are" >&2
          echo "translation, nonvacuity, canonicity and modelwf -- or all, or none." >&2
          exit 2 ;;
      esac
    done ;;
esac

# A specification is a signature and the two semantics it is read against, and
# --spec is the three of them named at once, by the convention the example in
# examples/cpc follows. It only fills a blank: naming one of the three
# explicitly overrides what the directory holds, and a file the directory does
# not have is left blank, so it becomes a stub like any other.
if [ -n "${SPEC_DIR}" ]; then
  [ -d "${SPEC_DIR}" ] || { echo "error: --spec directory ${SPEC_DIR} not found." >&2; exit 1; }
  [ -n "${SIGNATURE}" ]     || [ ! -f "${SPEC_DIR}/${CALCULUS}.eo" ]  || SIGNATURE="${SPEC_DIR}/${CALCULUS}.eo"
  [ -n "${SEMANTICS}" ]     || [ ! -f "${SPEC_DIR}/${CALCULUS}.eos" ] || SEMANTICS="${SPEC_DIR}/${CALCULUS}.eos"
  [ -n "${SMT_SEMANTICS}" ] || [ ! -f "${SPEC_DIR}/smt.eos" ]         || SMT_SEMANTICS="${SPEC_DIR}/smt.eos"
  if [ -z "${SIGNATURE}${SEMANTICS}${SMT_SEMANTICS}" ]; then
    echo "error: ${SPEC_DIR} holds none of ${CALCULUS}.eo, ${CALCULUS}.eos or smt.eos." >&2
    echo "A --spec directory names its files after the calculus; check --calculus." >&2
    exit 1
  fi
fi

# Which rules a reduced package keeps is a fact about the calculus, so a
# specification directory can name them, as it can carry its own tests. Only a
# calculus big enough to need one carries the file: examples/cpc has it and the
# other two examples do not.
if [ -z "${MINI_RULES}" ] && [ -n "${SPEC_DIR}" ] && [ -f "${SPEC_DIR}/mini-rules" ]; then
  MINI_RULES="$(tr '\n' ' ' < "${SPEC_DIR}/mini-rules" | tr -s ' ')"
fi

# A specification directory can state its own profile, as it can carry its
# tests and its mini rules: these are facts about the calculus it describes.
if [ -n "${SPEC_DIR}" ] && [ -f "${SPEC_DIR}/profile" ]; then
  # shellcheck source=/dev/null
  . "${SPEC_DIR}/profile"
fi
# The flag is asked for on this run and changes what is generated, so a profile
# does not undo it.
PROFILE_DATATYPES="${DATATYPES_FLAG:-${PROFILE_DATATYPES}}"

# The SMT-LIB semantics is the same for every calculus over ordinary SMT-LIB,
# so one snapshot of Logos's is kept, in defs/, and every run gets it unless a
# specification or --smt-semantics supplies another. A checker that wants the
# compiler's own fixture instead deletes install/defs/smt.eos; the install
# falls back to it.
SMT_SEMANTICS="${SMT_SEMANTICS:-${tool_root}/defs/smt.eos}"

for named in "${SIGNATURE}" "${SEMANTICS}" "${SMT_SEMANTICS}"; do
  [ -z "${named}" ] || [ -f "${named}" ] || {
    echo "error: ${named} not found." >&2
    exit 1
  }
done

# Whether the checker has datatypes at all. The compiler takes theories by need,
# but not datatypes: a proof may declare one whatever its signature says, so
# going without them is the calculus's to state, in its semantics. The semantics
# is what the compiler reads, so where it says so that settles the question, and
# otherwise --no-datatypes writes it there, see below.
excludes_datatypes() {
  sed 's/;.*//' "$1" | tr '\n' ' ' \
    | grep -qE '\([[:space:]]*define-feature[[:space:]]+datatypes[[:space:]]+:exclude[[:space:]]*\)'
}
case "${PROFILE_DATATYPES}" in
  yes|no) ;;
  *) echo 'error: PROFILE_DATATYPES must be yes or no.' >&2; exit 2 ;;
esac
if [ -n "${SEMANTICS}" ] && excludes_datatypes "${SEMANTICS}"; then
  if [ "${DATATYPES_FLAG}" = yes ]; then
    echo "error: --datatypes, but ${SEMANTICS} excludes them, with" >&2
    echo "(define-feature datatypes :exclude). Drop one or the other." >&2
    exit 2
  fi
  PROFILE_DATATYPES=no
fi

# Print paths relative to the caller when possible, so the suggested commands
# work both from the repository root and from outside the tool's directory.
rel() {
  case "$1" in
    "${caller_dir}/"*) printf '%s\n' "${1#"${caller_dir}/"}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

# The digest of the SMT-LIB semantics Logos is verified against, so a generated
# checker can tell whether the one it was given is that file unmodified. If it
# is, results Logos proves about SMT-LIB itself are candidates to reuse.
LOGOS_SMT_DIGEST="64b1ff317d73418ec43a1c6783322a5b"

# Where a generated checker points for the documentation that is not its own.
# Anything that describes checkers in general -- the anatomy, the design
# principles, what each `sorry` costs, what is not done yet -- lives in
# Eudaimonia and evolves there, so a generated checker links rather than
# carrying a copy that goes stale the day it is written.
EUDAIMONIA="https://github.com/ajreynol/eudaimonia"

EXE="$(printf '%s' "${CHECKER}" | tr '[:upper:]' '[:lower:]')"
CALCLOWER="$(printf '%s' "${CALCULUS}" | tr '[:upper:]' '[:lower:]')"
MINI_CALC="${CALCULUS}Mini"
if [ -n "${INTO_DIR}" ]; then
  # --into names the project directory itself, and the directory is the user's:
  # typically a repository they have just created. So it must exist, nothing in
  # it is deleted, and it may hold only what a freshly created repository does
  # and this run will not write -- .git and a licence. Anything else is refused
  # by name before a file is written, rather than overwritten or merged into.
  if [ -n "${OUT_DIR}" ] || [ "${FORCE}" = "1" ]; then
    echo "error: --into names the project directory itself, so it cannot be" >&2
    echo "combined with --out, --force or --clobber." >&2
    exit 2
  fi
  [ -d "${INTO_DIR}" ] || {
    echo "error: --into directory ${INTO_DIR} does not exist. Create it first" >&2
    echo "(mkdir, or git init), or use --out to have a new directory made." >&2
    exit 1
  }
  INTO_DIR="$(cd "${INTO_DIR}" && pwd)"
  blocking=()
  for entry in "${INTO_DIR}"/* "${INTO_DIR}"/.[!.]* "${INTO_DIR}"/..?*; do
    [ -e "${entry}" ] || [ -L "${entry}" ] || continue
    case "$(basename "${entry}")" in
      .git|LICENSE|LICENSE.*|LICENCE|LICENCE.*|COPYING|COPYING.*) ;;
      *) blocking+=("$(basename "${entry}")") ;;
    esac
  done
  if [ "${#blocking[@]}" -gt 0 ]; then
    echo "error: --into ${INTO_DIR} is not empty. It holds:" >&2
    printf '  %s\n' "${blocking[@]}" >&2
    echo >&2
    echo "Only .git and a licence may be there already, so that nothing of yours" >&2
    echo "is overwritten. A README.md or .gitignore from creating the repository" >&2
    echo "can be removed (git rm) and is written again by this run." >&2
    exit 1
  fi
  DEST="${INTO_DIR}"
else
  # checkers/ here unless told otherwise; see the note on --out in config.sh.
  OUT_DIR="${OUT_DIR:-${tool_root}/checkers}"
  DEST="${OUT_DIR}/${CHECKER}"
fi

if [ -z "${INTO_DIR}" ] && [ -d "${DEST}" ] && [ "${FORCE}" = "0" ] && [ "${CLOBBER}" = "0" ]; then
  echo "error: ${DEST} already exists. Pass --force to regenerate it." >&2
  exit 1
fi

# Regenerating writes the scaffolding again, and the scaffolding is all it is
# meant to replace. A checker that has been worked in holds things this cannot
# put back -- discharged rule proofs above all -- so it refuses rather than
# deleting them, and says what it found. Refreshing the *calculus* of an
# existing checker is its own installer's job, not this script's.
if [ -z "${INTO_DIR}" ] && [ -d "${DEST}" ] && [ "${CLOBBER}" = "0" ]; then
  at_risk=()
  # Guarded rather than piped blind: under pipefail a find over a directory that
  # does not exist fails the pipeline, and set -e then exited here silently --
  # which is every --force over a directory with no rule proofs yet.
  rules=0
  if [ -d "${DEST}/${CALCULUS}/Proofs/Rules" ]; then
    rules="$(find "${DEST}/${CALCULUS}/Proofs/Rules" -name '*.lean' | wc -l | tr -d ' ')"
  fi
  [ "${rules}" = "0" ] || at_risk+=("${rules} rule proof(s) under ${CALCULUS}/Proofs/Rules/")
  [ ! -d "${DEST}/.git" ] || at_risk+=("a git repository")
  if [ "${#at_risk[@]}" -gt 0 ]; then
    echo "error: ${DEST} has been worked in. It holds:" >&2
    printf '  %s\n' "${at_risk[@]}" >&2
    echo >&2
    echo "Regenerating deletes the directory, so this would destroy them." >&2
    echo >&2
    echo "To refresh the calculus from its signature instead, which keeps every" >&2
    echo "proof, use that checker's own installer:" >&2
    echo >&2
    echo "  cd $(rel "${DEST}") && install/install-${CALCLOWER}.sh" >&2
    echo >&2
    echo "To start over anyway and lose the above, pass --clobber." >&2
    echo "To fill a repository you have just created, use --into DIR instead." >&2
    exit 1
  fi
fi

# Substitute the four names into a template. The values are Lean identifiers, a
# toolchain version and a lowercased identifier, so none of them contains a
# character sed would read as part of the replacement.
#
# A template may hold lines for a calculus with datatypes and others for one
# without, between marks in comments of the file's own language:
#
#   -- $begin datatypes
#   -- $else datatypes
#   -- $end datatypes
#
# These are the marks the compiler's own templates use. No mark is written out.
render() {
  local source="$1" out="$2"
  if [ "${CPC_INVARIANTS}" = yes ] && [ -f "${templates_dir}/cpc/${source#pkg/}" ]; then
    source="cpc/${source#pkg/}"
  fi
  local template="${templates_dir}/${source}"
  [ -f "${template}" ] || { echo "error: template ${template} is missing." >&2; exit 1; }
  mkdir -p "$(dirname "${out}")"
  awk -v datatypes="${PROFILE_DATATYPES}" '
    /[$]begin datatypes/ { skip = (datatypes == "no"); next }
    /[$]else datatypes/  { skip = (datatypes != "no"); next }
    /[$]end datatypes/   { skip = 0; next }
    !skip' "${template}" |
  sed -e "s|@CHECKER@|${CHECKER}|g" \
      -e "s|@CALCULUS@|${CALCULUS}|g" \
      -e "s|@EXE@|${EXE}|g" \
      -e "s|@CALCLOWER@|${CALCLOWER}|g" \
      -e "s|@MINI@|${MINI_CALC}|g" \
      -e "s|@FORMAT@|${FORMAT}|g" \
      -e "s|@MINI_RULES@|${MINI_RULES}|g" \
      -e "s|@EUDAIMONIA@|${EUDAIMONIA}|g" \
      -e "s|@TOOLCHAIN@|${TOOLCHAIN}|g" \
      -e "s|@CPC_INVARIANTS@|${CPC_INVARIANTS}|g" \
      -e "s|@MINI_ENABLED@|${MINI}|g" \
      > "${out}"
}

# Render a template that is a script, and make it runnable.
render_exe() {
  render "$1" "$2"
  chmod +x "$2"
}

# A file the user supplies is copied verbatim; one they do not is the rendered
# stub, so the project has the file either way and says in it what it is for.
# md5 by whichever tool exists: md5sum is GNU, md5 is what macOS ships, and
# openssl is the fallback. Without one the digest checks are skipped rather than
# reporting a wrong answer.
file_digest() {
  if command -v md5sum >/dev/null 2>&1; then md5sum < "$1" | cut -d' ' -f1
  elif command -v md5 >/dev/null 2>&1; then md5 -q < "$1"
  elif command -v openssl >/dev/null 2>&1; then openssl md5 < "$1" | sed 's/.*= *//'
  else return 1
  fi
}

install_or_stub() {
  local given="$1" template="$2" out="$3"
  if [ -n "${given}" ]; then
    mkdir -p "$(dirname "${out}")"
    cp "${given}" "${out}"
    echo "    $(rel "${out}")  <- ${given}"
  else
    render "${template}" "${out}"
    echo "    $(rel "${out}")  (stub)"
  fi
}

# A signature is normally a *tree*: a root .eo that pulls in theories, programs
# and rule files with (include ...), laid out however its author chose. That is
# the shape a signature is written in, and the framework keeps it -- the files
# are copied into install/defs/ with their relative layout intact, so the
# includes still resolve and the project stays self-contained.
#
# Nothing is flattened and nothing is cached. install/defs/<Calculus>.eo becomes
# a one-line root naming the signature's own root, so the installer has the
# fixed entry point it expects without the tree being rewritten.
copy_signature_tree() {
  local sig="$1" dest_dir="$2" root_name="$3"
  python3 - "${sig}" "${dest_dir}" "${root_name}" <<'TREE'
import os, re, shutil, sys

sig, dest_dir, root_name = sys.argv[1], sys.argv[2], sys.argv[3]
INCLUDE = re.compile(r'^\s*\((?:include|reference)\s+"([^"]+)"')

# The include closure, following relative paths from each file's own directory.
seen, order, stack = set(), [], [os.path.abspath(sig)]
missing = []
while stack:
    path = stack.pop()
    if path in seen:
        continue
    seen.add(path)
    order.append(path)
    try:
        with open(path, encoding='utf-8') as fh:
            text = fh.read()
    except OSError:
        continue
    for line in text.splitlines():
        m = INCLUDE.match(line)
        if not m:
            continue
        target = os.path.normpath(os.path.join(os.path.dirname(path), m.group(1)))
        if os.path.isfile(target):
            stack.append(target)
        else:
            missing.append((path, m.group(1)))

if missing:
    for owner, name in missing:
        sys.stderr.write("error: %s includes %s, which does not exist\n" % (owner, name))
    sys.exit(1)

# Lay the tree out under a common base so the relative includes still resolve.
base = os.path.dirname(os.path.commonpath(order)) if len(order) > 1 else os.path.dirname(order[0])
if len(order) > 1:
    base = os.path.commonpath([os.path.dirname(p) for p in order])

for path in order:
    rel = os.path.relpath(path, base)
    out = os.path.join(dest_dir, rel)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copyfile(path, out)

# The fixed entry point the installer expects, naming the signature's own root.
root_rel = os.path.relpath(os.path.abspath(sig), base)
with open(os.path.join(dest_dir, root_name), 'w', encoding='utf-8') as fh:
    fh.write('; The signature of this calculus. Its own root is %s;\n'
             '; this file exists so the installer has a fixed entry point.\n'
             '(include "%s")\n' % (root_rel, root_rel))
print("%d" % len(order))
TREE
}


echo "==> Generating ${CHECKER}, a checker for ${CALCULUS}"
echo "    directory   ${DEST}"
echo "    executable  ${EXE}"
echo "    toolchain   ${TOOLCHAIN}"

# --into writes into a directory that is the user's and was checked to hold
# nothing this run writes, so it is never deleted.
[ -n "${INTO_DIR}" ] || rm -rf "${DEST}"
mkdir -p "${DEST}/${CALCULUS}/Proofs/Rules" "${DEST}/${CALCULUS}/Proofs/RuleSupport" "${DEST}/${CALCULUS}/Proofs/Invariants" \
         "${DEST}/install/defs" "${DEST}/${FORMAT}" \
         "${DEST}/scripts" "${DEST}/docs" "${DEST}/test/regress" \
         "${DEST}/.github/workflows"

# The reduced package is a second library, and only when there is one.
if [ "${MINI}" = "yes" ]; then
  MINI_LIB="$(printf '%s\n' \
    "# The reduced calculus: the same signature with a few rules, for developing" \
    "# proofs against something that builds in seconds. See ${MINI_CALC}.lean." \
    "[[lean_lib]]" \
    "name = \"${MINI_CALC}\"" \
    "roots = []" \
    "globs = [\"${MINI_CALC}\", \"${MINI_CALC}.${CHECKER}\", \"${MINI_CALC}.${CHECKER}Term\", \"${MINI_CALC}.${CHECKER}TermOrder\", \"${MINI_CALC}.SmtEval\", \"${MINI_CALC}.SmtSyntax\", \"${MINI_CALC}.SmtTyping\", \"${MINI_CALC}.SmtTranslate\", \"${MINI_CALC}.CmdTranslation\", \"${MINI_CALC}.TranslationChecks\"]" \
    "allowImportAll = true" \
    "")"
  MINI_TARGET=", \"${MINI_CALC}\""
else
  MINI_LIB=""
  MINI_TARGET=""
fi
render lakefile.toml.in   "${DEST}/lakefile.toml"
# Substituted after rendering: the value is multi-line, which sed cannot carry
# through a s|| replacement.
python3 - "${DEST}/lakefile.toml" "${MINI_LIB}" "${MINI_TARGET}" "${FORMAT}" <<'PYLAKE'
import sys, pathlib
path, lib, target, fmt = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
p = pathlib.Path(path); t = p.read_text()
# The blank line closing the stanza: command substitution eats it on the way in.
t = t.replace("@MINI_LIB@", lib + "\n\n" if lib else lib)
# Keyed on the format library's actual name, which --format-name can change.
anchor = 'defaultTargets = ["%s", ' % fmt
assert anchor in t, "lakefile default targets not found"
t = t.replace(anchor, 'defaultTargets = ["%s"%s, ' % (fmt, target))
p.write_text(t)
PYLAKE
render lean-toolchain.in  "${DEST}/lean-toolchain"
mkdir -p "${DEST}/licenses"
cp "${templates_dir}/licenses/lean-smt-AUTHORS" "${templates_dir}/licenses/lean-smt-LICENSE" "${DEST}/licenses/"
render Main.lean.in       "${DEST}/Main.lean"
render Root.lean.in       "${DEST}/${CALCULUS}.lean"
render README.md.in       "${DEST}/README.md"
# Instructions for coding agents. AGENTS.md is read by most of them; CLAUDE.md
# is what Claude Code reads, and imports it rather than repeating it.
render AGENTS.md.in       "${DEST}/AGENTS.md"
printf '@AGENTS.md\n' > "${DEST}/CLAUDE.md"

# The package, in the layout Logos's install/install-cpc.sh produces: the
# modules the signature compiler writes, and the hand-written ones it leaves
# alone. Each is a stub saying what belongs in it, which one it corresponds to
# in Logos, and which of the two kinds it is; the banner a stub carries is the
# difference, since a regeneration overwrites the one kind and not the other.
#
# Two of them are named after the checker rather than fixed, because that is
# what they are: the core checker and the term datatype it is written over.
# Logos calls them Cpc/Logos.lean and Cpc/LogosTerm.lean.
# Reading the Eunoia proof format. Hand-written, calculus-independent, and the
# thing the generated operator table plugs into.
render eunoia/Root.lean.in    "${DEST}/${FORMAT}.lean"
render eunoia/Sexp.lean.in    "${DEST}/${FORMAT}/Sexp.lean"
render eunoia/Parser.lean.in  "${DEST}/${FORMAT}/Parser.lean"
render eunoia/Parser/Core.lean.in "${DEST}/${FORMAT}/Parser/Core.lean"
render eunoia/Parser/Datatypes.lean.in "${DEST}/${FORMAT}/Parser/Datatypes.lean"

render pkg/SmtEval.lean.in        "${DEST}/${CALCULUS}/SmtEval.lean"
render pkg/Term.lean.in           "${DEST}/${CALCULUS}/${CHECKER}Term.lean"
render pkg/TermOrder.lean.in      "${DEST}/${CALCULUS}/${CHECKER}TermOrder.lean"
for module in SmtReal SmtSyntax SmtTyping SmtTranslate CmdTranslation TranslationChecks; do
  render "pkg/${module}.lean.in" "${DEST}/${CALCULUS}/${module}.lean"
done
render pkg/SmtModelDefs.lean.in   "${DEST}/${CALCULUS}/SmtModelDefs.lean"
render pkg/SmtValueOrder.lean.in  "${DEST}/${CALCULUS}/SmtValueOrder.lean"
render pkg/SmtModel.lean.in       "${DEST}/${CALCULUS}/SmtModel.lean"
render pkg/Spec.lean.in           "${DEST}/${CALCULUS}/Spec.lean"
render pkg/Checker.lean.in        "${DEST}/${CALCULUS}/${CHECKER}.lean"
render pkg/Parser.lean.in         "${DEST}/${CALCULUS}/Parser.lean"
render pkg/Api.lean.in            "${DEST}/${CALCULUS}/Api.lean"
render pkg/ApiChecks.lean.in      "${DEST}/${CALCULUS}/ApiChecks.lean"
render pkg/ApiCorrect.lean.in     "${DEST}/${CALCULUS}/ApiCorrect.lean"
render pkg/Diagnostics.lean.in    "${DEST}/${CALCULUS}/Diagnostics.lean"

render pkg/Proofs/Assumptions.lean.in  "${DEST}/${CALCULUS}/Proofs/Assumptions.lean"
for module in StaticTyping ModelEval Semantics Common; do
  render "pkg/Proofs/${module}.lean.in" "${DEST}/${CALCULUS}/Proofs/${module}.lean"
done
if [ "${CPC_INVARIANTS}" = yes ]; then
  for module in CheckerState StabilitySupport Invariants/Stability RuleSupport/Contract; do
    render "pkg/Proofs/${module}.lean.in" "${DEST}/${CALCULUS}/Proofs/${module}.lean"
  done
fi
render pkg/Proofs/CheckerCore.lean.in  "${DEST}/${CALCULUS}/Proofs/CheckerCore.lean"
render pkg/Proofs/RuleLemmas.lean.in   "${DEST}/${CALCULUS}/Proofs/RuleLemmas.lean"
render pkg/Proofs/Checker.lean.in      "${DEST}/${CALCULUS}/Proofs/Checker.lean"
# The front-end theorems: what the rule proofs stand on. The invariant slot and
# type preservation are always generated; the rest are opt-out, because a
# checker may not owe them -- a calculus whose translation is total needs no
# translation bridge, and one over Booleans alone owes little canonicity.
#
# Optional front-end statements remain independent of the checker proof seed.
# Open obligations compile with warnings and are reported by proof hygiene.
render pkg/Proofs/Invariants/Extra.lean.in \
       "${DEST}/${CALCULUS}/Proofs/Invariants/Extra.lean"
# Ported from Logos and proven: measured there to be byte-identical across two
# genuinely different calculi, and depending on nothing but the generated
# SmtModel. Shipped finished rather than stubbed.
render pkg/Proofs/TypePredicates.lean.in \
       "${DEST}/${CALCULUS}/Proofs/TypePredicates.lean"
render pkg/Proofs/TypeDefaults.lean.in \
       "${DEST}/${CALCULUS}/Proofs/TypeDefaults.lean"
render pkg/Proofs/TypeDefaultArms.lean.in \
       "${DEST}/${CALCULUS}/Proofs/TypeDefaultArms.lean"
render pkg/Proofs/TypePreservation.lean.in \
       "${DEST}/${CALCULUS}/Proofs/TypePreservation.lean"
want_theorem() {
  case "${THEOREMS}" in
    all) return 0 ;;
    none) return 1 ;;
    *) case ",${THEOREMS}," in *",$1,"*) return 0 ;; *) return 1 ;; esac ;;
  esac
}
want_theorem modelwf      && render pkg/ModelWf.lean.in \
       "${DEST}/${CALCULUS}/ModelWf.lean" || true
want_theorem translation  && render pkg/Proofs/TranslationTypePreservation.lean.in \
       "${DEST}/${CALCULUS}/Proofs/TranslationTypePreservation.lean" || true
want_theorem nonvacuity   && render pkg/Proofs/NonVacuity.lean.in \
       "${DEST}/${CALCULUS}/Proofs/NonVacuity.lean" || true
want_theorem canonicity   && render pkg/Proofs/Canonicity.lean.in \
       "${DEST}/${CALCULUS}/Proofs/Canonicity.lean" || true
render pkg/Proofs/RuleSupport/Support.lean.in \
       "${DEST}/${CALCULUS}/Proofs/RuleSupport/Support.lean"
render pkg/Proofs/Rules/README.md.in   "${DEST}/${CALCULUS}/Proofs/Rules/README.md"

# The development infrastructure, in the shape Logos has it: the checker owns
# the compiler that regenerates it, the scripts that build and check it, and
# the documentation of its own calculus. A generated directory is a project to
# work in, not only a package to build.
if [ "${MINI}" = "yes" ]; then
  echo "==> Generating ${MINI_CALC}, the reduced package"
  mkdir -p "${DEST}/${MINI_CALC}/Proofs/Rules" "${DEST}/${MINI_CALC}/Proofs/RuleSupport" \
           "${DEST}/${MINI_CALC}/Proofs/Invariants"
  render MiniRoot.lean.in "${DEST}/${MINI_CALC}.lean"
  # The same modules as the full package, under the reduced name. Api*, Parser
  # and Diagnostics are left out: nothing here reads a proof file.
  for spec in \
    "pkg/SmtEval.lean.in:SmtEval.lean" \
    "pkg/Term.lean.in:${CHECKER}Term.lean" \
    "pkg/TermOrder.lean.in:${CHECKER}TermOrder.lean" \
    "pkg/SmtReal.lean.in:SmtReal.lean" \
    "pkg/SmtSyntax.lean.in:SmtSyntax.lean" \
    "pkg/SmtTyping.lean.in:SmtTyping.lean" \
    "pkg/SmtTranslate.lean.in:SmtTranslate.lean" \
    "pkg/CmdTranslation.lean.in:CmdTranslation.lean" \
    "pkg/TranslationChecks.lean.in:TranslationChecks.lean" \
    "pkg/SmtModelDefs.lean.in:SmtModelDefs.lean" \
    "pkg/SmtValueOrder.lean.in:SmtValueOrder.lean" \
    "pkg/SmtModel.lean.in:SmtModel.lean" \
    "pkg/Spec.lean.in:Spec.lean" \
    "pkg/Checker.lean.in:${CHECKER}.lean" \
    "pkg/Proofs/Assumptions.lean.in:Proofs/Assumptions.lean" \
    "pkg/Proofs/StaticTyping.lean.in:Proofs/StaticTyping.lean" \
    "pkg/Proofs/ModelEval.lean.in:Proofs/ModelEval.lean" \
    "pkg/Proofs/Semantics.lean.in:Proofs/Semantics.lean" \
    "pkg/Proofs/Common.lean.in:Proofs/Common.lean" \
    "pkg/Proofs/CheckerCore.lean.in:Proofs/CheckerCore.lean" \
    "pkg/Proofs/RuleLemmas.lean.in:Proofs/RuleLemmas.lean" \
    "pkg/Proofs/Checker.lean.in:Proofs/Checker.lean" \
    "pkg/Proofs/Invariants/Extra.lean.in:Proofs/Invariants/Extra.lean" \
    "pkg/Proofs/TypePredicates.lean.in:Proofs/TypePredicates.lean" \
    "pkg/Proofs/TypeDefaults.lean.in:Proofs/TypeDefaults.lean" \
    "pkg/Proofs/TypeDefaultArms.lean.in:Proofs/TypeDefaultArms.lean" \
    "pkg/Proofs/TypePreservation.lean.in:Proofs/TypePreservation.lean" \
    "pkg/ModelWf.lean.in:ModelWf.lean" \
    "pkg/Proofs/RuleSupport/Support.lean.in:Proofs/RuleSupport/Support.lean" \
    "pkg/Proofs/Rules/README.md.in:Proofs/Rules/README.md" ; do
    src="${spec%%:*}"; dst="${spec#*:}"
    mkdir -p "$(dirname "${DEST}/${MINI_CALC}/${dst}")"
    ( CALCULUS="${MINI_CALC}"; render "${src}" "${DEST}/${MINI_CALC}/${dst}" )
  done
  if [ "${CPC_INVARIANTS}" = yes ]; then
    for module in CheckerState StabilitySupport Invariants/Stability RuleSupport/Contract; do
      ( CALCULUS="${MINI_CALC}"; render "pkg/Proofs/${module}.lean.in" "${DEST}/${MINI_CALC}/Proofs/${module}.lean" )
    done
  fi
  echo "    ${MINI_CALC}/ (rules: ${MINI_RULES:-none chosen yet})"
fi

render     install/README.md.in           "${DEST}/install/README.md"
render_exe install/get-eo-compiler.sh.in  "${DEST}/install/get-eo-compiler.sh"
render_exe install/install-sig.sh.in      "${DEST}/install/install-${CALCLOWER}.sh"

render_exe scripts/build.sh.in                "${DEST}/scripts/build.sh"
render_exe scripts/setup.sh.in                "${DEST}/scripts/setup.sh"
render_exe scripts/prepare-verification.sh.in "${DEST}/scripts/prepare-verification.sh"
render verification/lakefile.toml.in          "${DEST}/verification/lakefile.toml"
render lean-toolchain.in                     "${DEST}/verification/lean-toolchain"
if [ ! -f "${DEST}/${CALCULUS}/ModelWf.lean" ]; then
  sed -i.bak "s/, \"${CALCULUS}.ModelWf\"//g" "${DEST}/verification/lakefile.toml"
  rm -f "${DEST}/verification/lakefile.toml.bak"
fi
if [ "${MINI}" = yes ]; then
  cat >> "${DEST}/verification/lakefile.toml" <<EOF

[[lean_lib]]
name = "${MINI_CALC}Verification"
roots = []
globs = ["${MINI_CALC}.SmtReal", "${MINI_CALC}.SmtModelDefs", "${MINI_CALC}.SmtValueOrder", "${MINI_CALC}.SmtModel", "${MINI_CALC}.Spec", "${MINI_CALC}.ModelWf", "${MINI_CALC}.Proofs.+"]
allowImportAll = true
EOF
fi
render_exe scripts/check-proof-hygiene.sh.in  "${DEST}/scripts/check-proof-hygiene.sh"
render_exe scripts/run-ci.sh.in               "${DEST}/scripts/run-ci.sh"
# Whether an unproven rule can land silently. Off by default because a freshly
# generated checker has one `sorry` per rule of the signature, so a project that
# starts with hundreds of stubs would start red.
if [ "${HYGIENE_CI}" = "yes" ]; then
  sed -i.bak \
    -e 's|CI_GROUPS=(build modules regress ethos regeneration)|CI_GROUPS=(build modules regress ethos hygiene regeneration)|' \
    -e 's|CI_GROUPS=(build modules regeneration)|CI_GROUPS=(build modules hygiene regeneration)|' \
    "${DEST}/scripts/run-ci.sh"
  rm -f "${DEST}/scripts/run-ci.sh.bak"
fi
render_exe scripts/build-rules.sh.in          "${DEST}/scripts/build-rules.sh"
render_exe scripts/rule-status.sh.in          "${DEST}/scripts/rule-status.sh"
render_exe scripts/check-with-ethos.sh.in     "${DEST}/scripts/check-with-ethos.sh"

render docs/calculus.md.in     "${DEST}/docs/calculus.md"
render docs/development.md.in  "${DEST}/docs/development.md"

render gitignore.in            "${DEST}/.gitignore"
render ci/ci.yml.in            "${DEST}/.github/workflows/ci.yml"
render     test/regress-README.md.in "${DEST}/test/regress/README.md"
render_exe test/run.sh.in              "${DEST}/test/regress/run.sh"

echo "==> Installing the specification into install/defs"
if [ "${DUMMY_RULE}" = "yes" ] && [ -z "${SIGNATURE}" ] && [ -z "${SEMANTICS}" ]; then
  # A starter rather than a stub: one rule, its semantics, and proofs covering
  # every verdict. The point is that a new calculus begins from something that
  # compiles and runs, so the first thing to do is change a working checker
  # rather than fill in blanks.
  render starter/signature.eo.in   "${DEST}/install/defs/${CALCULUS}.eo"
  render starter/semantics.eos.in  "${DEST}/install/defs/${CALCULUS}.eos"
  echo "    $(rel "${DEST}/install/defs/${CALCULUS}.eo")  (starter, one rule)"
  echo "    $(rel "${DEST}/install/defs/${CALCULUS}.eos")  (starter)"
  for f in "${templates_dir}"/starter/test/*; do
    base="$(basename "${f}")"
    case "${base}" in
      *.in) render "starter/test/${base}" "${DEST}/test/regress/${base%.in}" ;;
      *) cp "${f}" "${DEST}/test/regress/${base}" ;;
    esac
  done
  echo "    $(rel "${DEST}/test/regress")  (starter proofs, one per verdict)"
else
  if [ -n "${SIGNATURE}" ] && grep -qE '^[[:space:]]*\((include|reference)[[:space:]]' "${SIGNATURE}" 2>/dev/null; then
    mkdir -p "${DEST}/install/defs"
    n_files="$(copy_signature_tree "${SIGNATURE}" "${DEST}/install/defs" "${CALCULUS}.eo")" || exit 1
    echo "    $(rel "${DEST}/install/defs")/  <- ${SIGNATURE} and its includes (${n_files} files)"
  else
    install_or_stub "${SIGNATURE}"     signature.eo.in  "${DEST}/install/defs/${CALCULUS}.eo"
  fi
  install_or_stub "${SEMANTICS}"     semantics.eos.in "${DEST}/install/defs/${CALCULUS}.eos"
fi
# The SMT-LIB semantics is the one file with no stub: leaving it out means the
# calculus is written against whatever base semantics the toolchain supplies,
# which is a choice rather than something left to fill in.
if [ -n "${SPEC_DIR}" ] && [ -d "${SPEC_DIR}/test" ]; then
  # A proof is written in the calculus its signature declares, so regression
  # proofs belong with the specification rather than with the generator.
  copied=0
  for f in "${SPEC_DIR}"/test/*; do
    [ -f "${f}" ] || continue
    cp "${f}" "${DEST}/test/regress/"
    copied=$((copied + 1))
  done
  [ "${copied}" = "0" ] || echo "    $(rel "${DEST}/test/regress")  <- ${SPEC_DIR}/test (${copied} file(s))"
fi

if [ -n "${SMT_SEMANTICS}" ]; then
  cp "${SMT_SEMANTICS}" "${DEST}/install/defs/smt.eos"
  echo "    $(rel "${DEST}/install/defs/smt.eos")  <- ${SMT_SEMANTICS}"
fi

# Leaving datatypes out is two edits to the project's copies of the semantics.
if [ "${PROFILE_DATATYPES}" = no ]; then
  if ! excludes_datatypes "${DEST}/install/defs/${CALCULUS}.eos"; then
    cat >> "${DEST}/install/defs/${CALCULUS}.eos" <<'EXCLUDE'

; No proof of this calculus declares a datatype, so the checker, its model and
; its proofs go without them. The compiler cannot tell from the signature, since
; a proof may declare one that its signature does not mention.
(define-feature datatypes :exclude)
EXCLUDE
    echo "    $(rel "${DEST}/install/defs/${CALCULUS}.eos")  excludes datatypes"
  fi
  # `:keep` says an entry is needed whatever the calculus, and the compiler
  # refuses one over datatypes where they are excluded. Logos has datatypes, so
  # its semantics says it of every program over them, where it changes nothing:
  # what a calculus with datatypes needs of these is taken by need. This does
  # nothing to a file that does not say it.
  if [ -f "${DEST}/install/defs/smt.eos" ]; then
    python3 - "${DEST}/install/defs/smt.eos" "$(rel "${DEST}/install/defs/smt.eos")" <<'UNKEEP'
import pathlib, re, sys
path = pathlib.Path(sys.argv[1])
entries = re.split(r'\n(?=\()', path.read_text(encoding='utf-8'))
over_datatypes = re.compile(r'SmtDatatype|\$vsm_(?:Apply|DtCons)\b')
dropped = 0
for i, entry in enumerate(entries):
    if over_datatypes.search(re.sub(r';.*', '', entry)):
        entries[i], n = re.subn(r'\n  :keep(?=\n)', '', entry, count=1)
        dropped += n
if dropped:
    path.write_text('\n'.join(entries), encoding='utf-8')
    print('    %s  no longer keeps its %d programs over datatypes' % (sys.argv[2], dropped))
UNKEEP
  fi
elif grep -rqE '^[[:space:]]*\(declare-(rule|const|parameterized-const)' "${DEST}/install/defs" --include='*.eo' \
  && ! grep -rqE 'declare-datatype|eo::dt_(constructors|selectors)' "${DEST}/install/defs" --include='*.eo'; then
  echo "    note: the signature mentions no datatypes. If no proof will declare one"
  echo "          either, --no-datatypes leaves them out of the checker and its proofs."
fi

# The starter signature is known: one rule, no assumption discharge, no list
# premises, no indexed operators. Recording that rather than the conservative
# defaults means a starter project's profile is right from the first install.
if [ "${DUMMY_RULE}" = "yes" ] && [ -z "${SIGNATURE}" ]; then
  PROFILE_SCOPES=no
  PROFILE_LIST_PREMISES=no
  PROFILE_INDEXED_OPS=0
fi

# Whether the SMT-LIB semantics is Logos's is a property of the file, so it is
# measured rather than asked. Anything else -- absent, or modified -- is `no`.
PROFILE_LOGOS_SMT="no"
if [ -f "${DEST}/install/defs/smt.eos" ]; then
  [ "$(file_digest "${DEST}/install/defs/smt.eos" 2>/dev/null || true)" != "${LOGOS_SMT_DIGEST}" ] \
    || PROFILE_LOGOS_SMT="yes"
fi

echo "==> Recording the calculus profile"
render profile.conf.in "${DEST}/install/defs/profile.conf"
sed -i.bak \
  -e "s|^PROFILE_SCOPES=.*|PROFILE_SCOPES=${PROFILE_SCOPES}|" \
  -e "s|^PROFILE_LIST_PREMISES=.*|PROFILE_LIST_PREMISES=${PROFILE_LIST_PREMISES}|" \
  -e "s|^PROFILE_DATATYPES=.*|PROFILE_DATATYPES=${PROFILE_DATATYPES}|" \
  -e "s|^PROFILE_BINDERS=.*|PROFILE_BINDERS=${PROFILE_BINDERS}|" \
  -e "s|^PROFILE_VALUE_ORDERING=.*|PROFILE_VALUE_ORDERING=${PROFILE_VALUE_ORDERING}|" \
  -e "s|^PROFILE_LOGOS_SMT=.*|PROFILE_LOGOS_SMT=${PROFILE_LOGOS_SMT}|" \
  -e "s|^PROFILE_INDEXED_OPS=.*|PROFILE_INDEXED_OPS=${PROFILE_INDEXED_OPS}|" \
  -e "s|^PROFILE_PARSER=.*|PROFILE_PARSER=${PROFILE_PARSER}|" \
  "${DEST}/install/defs/profile.conf"
rm -f "${DEST}/install/defs/profile.conf.bak"
for k in SCOPES LIST_PREMISES DATATYPES BINDERS VALUE_ORDERING INDEXED_OPS LOGOS_SMT PARSER; do
  eval "v=\${PROFILE_${k}}"
  printf '    %-22s %s\n' "$(printf '%s' "${k}" | tr 'A-Z_' 'a-z-')" "${v}"
done

if [ "${MINI}" = "yes" ]; then
  MINI_HINT="  install/install-${CALCLOWER}.sh --mini    # the reduced package
"
else
  MINI_HINT=""
fi

GIT_HINT=""
if [ -d "${DEST}/.git" ]; then
  GIT_HINT="
Nothing has been committed. To record the generated project:

  git -C $(rel "${DEST}") add -A && git -C $(rel "${DEST}") commit -m \"Generate ${CHECKER}\"
"
fi

cat <<DONE

==> Done.

  cd $(rel "${DEST}")
  scripts/setup.sh                   # compiler, signature installation, build
  test/regress/run.sh

To prepare the optional verification environment and build the soundness scaffold:

  scripts/setup.sh --proofs

Checker invariants initialized from CPC: ${CPC_INVARIANTS}.
Rule proofs and semantic bridge obligations still need to be discharged.
${MINI_HINT}${GIT_HINT}

See its README.md, docs/development.md and install/README.md.
DONE
