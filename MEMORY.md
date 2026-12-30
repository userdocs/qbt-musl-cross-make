# Project Memory: qbt-musl-cross-make

This file serves as a persistent context log for AI assistants to understand the current state, recent decisions, and technical constraints of the repository.

## Project State

- **Focus**: Building and releasing Alpine-aligned cross-compilation toolchains (GCC, Binutils, musl, Linux kernel headers, zlib, and `mold`) across supported target triples in `triples.json`.
- **Current Milestone**: Unified `.agents/` + `AGENTS.md` configuration with model routing, bounded Phase 0–5 script auditing, and parallel `tools/dev/verify.bash` static lint gates.

## Key Technical Decisions

- **Dual Repository Variants (`[OWNER]/qbt-musl-cross-make` vs. `[OWNER]/musl-cross-make`)**:
  - `qbt-musl-cross-make` builds a **fully static host toolchain without LTO** (`-static --static` in `LINKER_FLAGS`, `--disable-shared`, `--disable-plugins`, `--disable-lto` in `config.mak`, `+crt-static` for `mold` in `litecross/Makefile`, and `llvm-libunwind-static` + `zlib-static` on Alpine). Static musl host binaries cannot `dlopen` LTO plugins, so never enable LTO or linker plugins here.
  - `musl-cross-make` keeps **host musl dynamic with LTO plugin support** (`--enable-shared`, `--enable-lto`, `--enable-plugins`, `--enable-plugin`, no `-static --static` in `LINKER_FLAGS`, and `-crt-static` for `mold` in `litecross/Makefile`). Never force `-static`/`--static` onto host `LINKER_FLAGS` or disable LTO/plugins there.
- **Static Target Linking**: Always pass `--static` (paired with `-static` where appropriate, or `-Wl,-static` / `--static` through GNU libtool) so POSIX threads and archives link statically. Set `LDFLAGS` only when linking, never when building static libraries.
- **Mindset**: Prioritize build reproducibility, explicit error handling, minimal scoped changes, and preservation of upstream `musl-cross-make` compatibility where not intentionally diverged in `changes-to-mcm.md`.

## Deliberate Decisions

- **Preserve POSIX `#!/bin/sh` in `cowpatch.sh`**: `cowpatch.sh` is an upstream Rich Felker script. Do not convert it to `#!/bin/bash`, reformat it with `shfmt`, or patch its intentional `getopts` passthrough warnings (`SC2213`/`SC2220`); validate it with `sh -n` only.
- **External `help/patch_verify.bash` development & test suite**: Active development and unit/integration tests for `help/patch_verify.bash` live in `[OWNER]/voding` (`musl-cross-make`). Do not scaffold a duplicate test suite in this repository unprompted.
- **Shared model-routing and delegation templates**: `.agents/rules/model-routing.md`, `.agents/skills/script-audit/SKILL.md`, `.claude/agents/{Explore,implementer,reviewer}.md`, `.claude/commands/audit.md`, `.claude/settings.json`, `CLAUDE.md`, `GEMINI.md`, and `tools/dev/verify.bash` are shared across `[OWNER]` repositories and must remain byte-identical; repository-specific customization belongs strictly in `tools/dev/verify.conf.bash` and `.agents/rules/repo-context.md`.
- **`mold` v3.1+ Cargo build (`c1620d3`)**: `mold` >= 3.1.0 renamed its binary Cargo package from `mold-cli` to `mold`, embeds `mold-wrapper.so` inside the `mold` executable, bundles `zlib-rs`, and sets `-Ctarget-feature=-crt-static` on musl targets in `.cargo/config.toml`. Keep passing `$(MOLD_STATIC_RUSTFLAGS)` via `cargo rustc ... -p mold --bin mold --` so `+crt-static` overrides `.cargo/config.toml` on the final binary link in `qbt-musl-cross-make` without affecting host proc-macros.
- **Quiet `tar` extraction in `Makefile` (`c1620d3`)**: Keep `tar zxf` / `jxf` / `Jxf` without `-v`; verbose extraction emits ~310,000 lines per matrix job and causes `gh run view --log-failed` HTTP/2 stream cancellations in `ci-auto-rerun-failed-jobs`.

## Recent Changes (2026-12-25)

- **Unified Claude + Gemini/Antigravity routing & MCP rules**: Added `trigger: always_on`, side-by-side Gemini/Antigravity routing (`research`/`self`, `flash_lite -> flash -> inherit -> pro`), and harness-agnostic MCP efficiency rules to `.agents/rules/model-routing.md`, added `GEMINI.md`, and synced the modernized AI and `tools/dev/verify*.bash` stack across both `[OWNER]/qbt-musl-cross-make` and `[OWNER]/musl-cross-make`.
- **AI tooling & verification framework (2026-12-24)**: Added `.agents/rules/model-routing.md`, `.claude/agents/{Explore,implementer,reviewer}.md`, `.claude/settings.json`, `tools/dev/verify.bash`, lint-only `tools/dev/verify.conf.bash` (`syntax`, `shellcheck`, `shfmt`, optional `zizmor`), `MEMORY.md`, Phase 0–4 `script-audit`, and `repo-context.md` `Delegation` rules.
- **`mold` 3.1.0 build & CI log fix (`c1620d3`, `d5ceee3`)**: Updated `litecross/Makefile` from `-p mold-cli` to `-p mold` for `mold` 3.1.0, removed `-v` from `Makefile` tarball extraction, and added step summaries to `ci-checks.yml`.

## Known Gotchas & Constraints

- **I/O**: Never use `echo` in project Bash scripts; use `printf '%s'` for literal strings and `printf '%b'` for escape sequences.
- **Variables**: Use `lowercase` for script-local variables and `UPPERCASE` only for exported environment, Make, or Docker settings.
- **Privacy**: Sanitize all tracked documentation (`MEMORY.md`, rules, comments); use `[OWNER]/[REPO]` placeholders instead of personal paths or tokens.
- **Pre-commit exec bit (Windows)**: New scripts stage as `100644` when `core.fileMode=false`; `.pre-commit-config.yaml` (`make-scripts-executable`) runs `git add --chmod=+x` on `builder-helper.bash`, `cowpatch.sh`, `help/*.{bash,sh}`, and `tools/dev/*.bash`.
- **EditorConfig**: `.md`, `.json`, `.yml`, and `.yaml` use 2-space indentation; shell scripts and Makefiles use tabs (`tab_width = 4`), LF line endings, and final newlines.
- **`git.musl-libc.org/cgit/` Basic Auth**: `https://git.musl-libc.org/cgit/` gates snapshot downloads behind anti-crawler HTTP Basic Auth (`guest:guest`), configured via `https://guest:guest@git.musl-libc.org/cgit/musl/snapshot` in `source_urls.mak` and `.github/workflows/ci-check-new-releases.yml` (always pair `curl` archive downloads with `-f`/`--fail` so HTTP error responses are never hashed into `hashes/*.sha1`).
