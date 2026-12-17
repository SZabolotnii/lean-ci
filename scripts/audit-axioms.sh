#!/usr/bin/env bash
# Axiom audit for a Lean 4 project.
#
# Usage (from the project root, after `lake build`):
#   audit-axioms.sh [--allow AXIOM]... [--ns NAMESPACE]... ROOT...
#
# ROOT is a top-level module of the project (e.g. PATP). The script imports
# every ROOT, takes every declaration whose namespace root is the root of a
# ROOT (private declarations included), computes its axioms as `#print axioms`
# would (--ns adds a namespace root to audit without importing a module of
# that name), and fails on anything beyond propext, Classical.choice, Quot.sound
# and the names given with --allow. So `sorry` (sorryAx), `native_decide`
# (Lean.ofReduceBool, Lean.trustCompiler) and declared `axiom`s fail it. It also fails if no
# declaration matches, so a wrong ROOT cannot pass silently.
set -euo pipefail

extra=()
roots=()
nss=()
while [ $# -gt 0 ]; do
  case "$1" in
    --allow) extra+=("$2"); shift 2 ;;
    --ns) nss+=("$2"); shift 2 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) roots+=("$1"); shift ;;
  esac
done
[ ${#roots[@]} -gt 0 ] || { echo "usage: $0 [--allow AXIOM]... [--ns NAMESPACE]... ROOT..." >&2; exit 2; }

re='^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*$'
for n in "${roots[@]}" ${extra[@]+"${extra[@]}"} ${nss[@]+"${nss[@]}"}; do
  [[ $n =~ $re ]] || { echo "invalid Lean name: $n" >&2; exit 2; }
done

names() { local out=""; for n in "$@"; do out+="\`$n, "; done; echo "[${out%, }]"; }

dir=$(mktemp -d)
file="$dir/CheckAxioms.lean"
{
  echo "import Lean"
  for r in "${roots[@]}"; do echo "import $r"; done
  echo
  echo "open Lean Elab Command"
  echo
  echo "def projectRoots : List Name := ($(names "${roots[@]}" ${nss[@]+"${nss[@]}"})).map Name.getRoot"
  echo "def allowedAxioms : List Name :="
  echo "  [\`\`propext, \`\`Classical.choice, \`\`Quot.sound] ++ $(names ${extra[@]+"${extra[@]}"})"
  cat <<'EOF'

elab "#audit_project_axioms" : command => do
  let env ← getEnv
  -- `privateToUserName` strips the `_private.…` prefix, so private
  -- declarations are audited too; `collectAxioms` still gets the real name.
  let decls := env.constants.fold (init := (#[] : Array (Name × ConstantInfo)))
    fun acc n ci =>
      if projectRoots.contains (privateToUserName n).getRoot then acc.push (n, ci) else acc
  if decls.isEmpty then
    throwError m!"No declarations found under {projectRoots}: check the roots."
  let mut theorems := 0
  let mut bad : Array (Name × Array Name) := #[]
  for (n, ci) in decls do
    if ci matches .thmInfo _ then theorems := theorems + 1
    let axs ← collectAxioms n
    let extra := axs.filter (fun a => !allowedAxioms.contains a)
    unless extra.isEmpty do bad := bad.push (n, extra)
  logInfo m!"Checked {decls.size} declarations ({theorems} theorems) in {projectRoots}."
  if bad.isEmpty then
    logInfo m!"OK: only {allowedAxioms} are used."
  else
    let lines := bad.toList.map fun (n, axs) => m!"  {n}: {axs.toList}"
    throwError m!"Non-standard axioms found in {bad.size} declarations:\n" ++
      MessageData.joinSep lines "\n"

#audit_project_axioms
EOF
} > "$file"

lake env lean "$file"
