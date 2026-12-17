# lean-ci

A reusable GitHub Actions workflow for Lean 4 code supplements of papers:
`lake build` plus an axiom audit.

The audit takes every declaration in the project's namespaces, private ones
included, and lists the axioms behind it, as `#print axioms` would. It fails on
anything beyond `propext`, `Classical.choice` and `Quot.sound`, so a `sorry`, a
`native_decide` or a declared `axiom` fails it. It also fails when the given
roots match no declaration, so a wrong setting cannot pass silently.

A passing run shows that the project compiles and rests on the standard axioms.
It does not show that the Lean statements match the theorems in the paper.

## Use in a repository

`.github/workflows/lean.yml`:

```yaml
name: Lean

on:
  push:
    branches: [main]
  pull_request:
  workflow_dispatch:

# Limits the token the called workflow gets, whatever lean-ci contains.
permissions:
  contents: read

jobs:
  lean:
    uses: SZabolotnii/lean-ci/.github/workflows/lean.yml@v1
    with:
      roots: "PATP HLPATP"            # top-level modules = namespace roots
      # extra-namespaces: "CFPLS"       # namespace roots that are not module names
      # allow-axioms: "Lean.ofReduceBool Lean.trustCompiler"  # only if native_decide is intended
```

Badge for the README (replace `OWNER/REPO`):

```markdown
[![Lean](https://github.com/OWNER/REPO/actions/workflows/lean.yml/badge.svg)](https://github.com/OWNER/REPO/actions/workflows/lean.yml)
```

Each `roots` entry is imported, and its namespace root (`PATP` for
`PATP.Basis`) selects the declarations to audit. Declarations outside these
namespaces are not audited; keep the project's code inside them.

## Run locally

From the project root, after `lake build`:

```sh
bash <(curl -sL https://raw.githubusercontent.com/SZabolotnii/lean-ci/v1/scripts/audit-axioms.sh) PATP HLPATP
```

## Versions

Callers pin `@v1`, a branch that moves to compatible fixes; a change that can
break a caller gets `v2`. The workflow fetches the audit script from the same
`v1` branch. `.github/workflows/self-test.yml` checks the script against clean and
deliberately broken libraries in `test/` on every push.

## New repositories

Start from the template
[`lean-paper-supplement-template`](https://github.com/SZabolotnii/lean-paper-supplement-template).

## Licence

MIT.
