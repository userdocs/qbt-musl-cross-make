---
trigger: always_on
---

# Repository Context — `musl-cross-make` & `qbt-musl-cross-make`

`userdocs/musl-cross-make` and `userdocs/qbt-musl-cross-make` share the same codebase, scripts, and AI helper files, differing in whether host toolchain binaries are linked statically or keep libc dynamic for LTO plugin loading. Other unrelated repositories carry their own `.agents/rules/repo-context.md` at this path.

## Active Repository Variant (`musl-cross-make` vs. `qbt-musl-cross-make`)

Always check `config.mak` (alongside `README.md` line 1 or `git remote get-url origin`) to determine which variant you are working in:

- **`qbt-musl-cross-make` (fully static host toolchain, no LTO):**
  - `config.mak`: `LINKER_FLAGS` includes `-static --static`; `COMMON_CONFIG` sets `--disable-shared` and `--disable-plugins`; `GCC_CONFIG` sets `--with-stage1-ldflags="${TOOLCHAIN_STATIC_FLAGS}"`, `--with-boot-ldflags="${TOOLCHAIN_STATIC_FLAGS}"`, and `--disable-lto`.
  - `litecross/Makefile`: `MOLD_STATIC_RUSTFLAGS` uses `-C target-feature=+crt-static` (fully static `mold`).
  - Alpine build dependencies (`.github/workflows/ci-mcm-build.yml` & `builder-helper.bash`): requires `llvm-libunwind-static` and `zlib-static`.
  - **Constraint:** Never add `-flto`, `-fuse-linker-plugin`, or `--enable-lto` / `--enable-plugins` / `--enable-plugin`.
- **`musl-cross-make` (dynamic host toolchain with LTO plugin support):**
  - `config.mak`: `LINKER_FLAGS` omits `-static --static`; `COMMON_CONFIG` sets `--enable-shared` and `--enable-lto`; `BINUTILS_CONFIG` sets `--enable-plugins` (with `--disable-shared`); `GCC_CONFIG` sets `--enable-plugin`.
  - `litecross/Makefile`: `MOLD_STATIC_RUSTFLAGS` uses `-C target-feature=-crt-static` so host musl stays dynamic and `mold`, GCC, and binutils can `dlopen` the LTO plugin.
  - Alpine build dependencies: omits `llvm-libunwind-static` and `zlib-static`.
  - **Constraint:** Never force `-static` / `--static` onto host `LINKER_FLAGS` or disable LTO/plugins.

## External Development & Test Suites

- **`help/patch_verify.bash`**: Active development and its test suites live at `https://github.com/userdocs/voding/tree/main/musl-cross-make`. Do not assume `help/patch_verify.bash` has no tests simply because none are stored in this repository; consult or surface that upstream repository when auditing or modifying `help/patch_verify.bash`.

## Scripts & Configuration Layout

- `builder-helper.bash`: Harmonized local Docker helper for building target triples from `triples.json` (auto-detects static vs. dynamic/LTO mode from `config.mak` to toggle `llvm-libunwind-static` and `zlib-static`).
- `help/patch_verify.bash`: Bash utility for validating and applying `.patch` / `.diff` sets against git repositories or plain directories.
- `help/delete_workflow_runs.sh`: GitHub CLI helper for deleting workflow runs.
- `cowpatch.sh`: Upstream `musl-cross-make` copy-on-write patch helper by Rich Felker (`#!/bin/sh` — preserve POSIX `sh` compatibility rather than converting to `#!/bin/bash`).
- `config.mak`, `versions.mak`, `source_urls.mak`, `triples.json`: Split toolchain build configuration, component versions, source URLs, and target architecture definitions (with GCC/Binutils reference docs under `help/`).

## Tests, Changelog, and CI Checks

- **Local test suite:** None in either repository (cross-compiled toolchain outputs are integration-tested in `.github/workflows/ci-docker-test.yml`; `help/patch_verify.bash` unit/integration tests live in the external `userdocs/voding` repository above).
- **Changelog:** No `changelog.md` exists in either repository (`changes-to-mcm.md` documents structural differences from upstream `richfelker/musl-cross-make`, not per-release bugfix notes).
- **CI lint settings (`.github/workflows/ci-checks.yml`):**
  - `SHELLCHECK_OPTS`: `-e SC2034,SC1091`
  - `SHFMT_OPTS`: `-ci -sr -i 0`
  - Formatting enforced across tracked files (excluding `docs/` and `patches/`) via `editorconfig-checker` against `.editorconfig` (UTF-8, LF line endings, tabs width 4 for scripts/Makefiles, 2 spaces for `.md`/`.json`/`.yml`/`.yaml`).
