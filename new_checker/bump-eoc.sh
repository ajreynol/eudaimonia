#!/usr/bin/env bash
# Advance the compiler pin. Semantics are maintained in Logos and stay fixed
# unless --refresh-smt explicitly requests the compiler's SMT fixture instead.
set -euo pipefail

usage() {
  cat <<'USAGE'
usage: new_checker/bump-eoc.sh [--commit <sha>] [--refresh-smt] [--dry-run]

  --commit <sha>  pin this commit instead of the head of Ethos main
  --refresh-smt   also replace defs/smt.eos with the compiler's fixture
  --dry-run       report what would change, write nothing

By default only templates/install/get-eo-compiler.sh.in changes. Both semantics
snapshots remain the Logos-maintained versions. Review compatibility and run
new_checker/run-ci.sh after changing the compiler.

--refresh-smt is for testing a compiler fixture. It preserves CPC semantics
and the digest identifying the pinned Logos semantics, so modified snapshots
are reported as logos-smt=no. Updating the Logos baseline requires reviewing
its semantics and proof templates together.
USAGE
}

COMMIT=""; DRY=0; REFRESH=0
while [ $# -gt 0 ]; do
  case "$1" in
    --commit) COMMIT="${2:?--commit requires a value}"; shift 2 ;;
    --commit=*) COMMIT="${1#*=}"; shift ;;
    --refresh-smt) REFRESH=1; shift ;;
    --dry-run) DRY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unrecognized option $1" >&2; usage >&2; exit 2 ;;
  esac
done

tool_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${tool_root}"
PIN_FILE="templates/install/get-eo-compiler.sh.in"
if [ -z "${COMMIT}" ]; then
  echo '==> Resolving Ethos main'
  COMMIT="$(git ls-remote --exit-code https://github.com/cvc5/ethos.git refs/heads/main | cut -f1)"
fi
[[ "${COMMIT}" =~ ^[0-9a-f]{40}$ ]] || {
  echo 'error: --commit wants a full 40-character sha' >&2; exit 1;
}
OLD_PIN="$(sed -n 's/^ETHOS_VERSION="\([0-9a-f]\{40\}\)"$/\1/p' "${PIN_FILE}")"
[ -n "${OLD_PIN}" ] || { echo "error: no ETHOS_VERSION found in ${PIN_FILE}" >&2; exit 1; }

# Download and validate before making any changes to the pin or snapshots.
if [ "${REFRESH}" = 1 ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "${tmp}"' EXIT
  url="https://raw.githubusercontent.com/cvc5/ethos/${COMMIT}/tools/eoc/semantics/smt.eos"
  if command -v curl >/dev/null 2>&1; then curl -sSfL "${url}" -o "${tmp}/smt.eos"
  elif command -v wget >/dev/null 2>&1; then wget -q -O "${tmp}/smt.eos" "${url}"
  else echo 'error: curl or wget is required for --refresh-smt' >&2; exit 1
  fi
  grep -q SmtValue "${tmp}/smt.eos" || {
    echo 'error: downloaded file does not look like SMT semantics' >&2; exit 1;
  }
fi

changed=0
report() {
  if [ "$2" = 1 ]; then printf '    %-42s updated\n' "$1"; changed=1
  else printf '    %-42s unchanged\n' "$1"; fi
}

echo "==> Compiler ${COMMIT}"
if [ "${OLD_PIN}" != "${COMMIT}" ]; then
  if [ "${DRY}" = 0 ]; then
    sed -i.bak "s/^ETHOS_VERSION=\"${OLD_PIN}\"$/ETHOS_VERSION=\"${COMMIT}\"/" "${PIN_FILE}"
    rm -f "${PIN_FILE}.bak"
  fi
  report "${PIN_FILE}" 1
else
  report "${PIN_FILE}" 0
fi
if [ "${REFRESH}" = 1 ]; then
  for f in defs/smt.eos; do
    if cmp -s "${tmp}/smt.eos" "${f}"; then report "${f}" 0
    else
      [ "${DRY}" = 1 ] || cp "${tmp}/smt.eos" "${f}"
      report "${f}" 1
    fi
  done
else
  echo '    Preserving the Logos semantics snapshots (defs/smt.eos, examples/cpc/Cpc.eos).'
fi
if [ "${DRY}" = 1 ]; then
  echo 'Dry run: nothing was written.'
elif [ "${changed}" = 0 ]; then
  echo 'Already up to date.'
else
  echo 'Run new_checker/run-ci.sh to check the compiler, semantics and proof templates together.'
fi
