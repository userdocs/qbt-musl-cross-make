---
trigger: always_on
---

# Repository Context — qbt-musl-cross-make

This file contains repository-specific context unique to `qbt-musl-cross-make`. Every related repository carries its own `.agents/rules/repo-context.md` at this same path while sharing the portable AI guideline and skill files.

## External Development & Test Suites

- **`help/patch_verify.bash`**: Active development and its test suites live at `https://github.com/userdocs/voding/tree/main/musl-cross-make`. Do not assume `help/patch_verify.bash` has no tests simply because none are stored in this repository; consult or surface that upstream repository when auditing or modifying `help/patch_verify.bash`.

## Scripts & Configuration Layout

- `builder-helper.bash`: Interactive local Docker helper for building target triples defined in `triples.json`.
- `help/patch_verify.bash`: Bash utility for validating and applying `.patch` / `.diff` sets against git repositories or plain directories.
- `help/delete_workflow_runs.sh`: GitHub CLI helper for deleting workflow runs.
- `cowpatch.sh`: Upstream `musl-cross-make` copy-on-write patch helper by Rich Felker (`#!/bin/sh` — preserve POSIX `sh` compatibility rather than converting to `#!/bin/bash`).
- `config.mak`, `versions.mak`, `source_urls.mak`, `triples.json`: Split toolchain build configuration, component versions, source URLs, and target architecture definitions (with GCC/Binutils reference docs under `help/`).

## Tests, Changelog, and CI Checks

- **Local test suite:** None in this repository (cross-compiled toolchain outputs are integration-tested in `.github/workflows/ci-docker-test.yml`; `help/patch_verify.bash` unit/integration tests live in the external `userdocs/voding` repository above).
- **Changelog:** No `changelog.md` exists in this repository (`changes-to-mcm.md` documents structural differences from upstream `musl-cross-make`, not per-release bugfix notes).
- **CI lint settings (`.github/workflows/ci-checks.yml`):**
  - `SHELLCHECK_OPTS`: `-e SC2034,SC1091`
  - `SHFMT_OPTS`: `-ci -sr -i 0`
  - Formatting enforced across tracked files (excluding `docs/` and `patches/`) via `editorconfig-checker` against `.editorconfig` (UTF-8, LF line endings, tabs width 4 for scripts/Makefiles, 2 spaces for `.md`/`.json`/`.yml`/`.yaml`).
