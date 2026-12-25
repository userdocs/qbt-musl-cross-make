# Repository & Cross-Project Instructions

## Repository-Specific Context

- Always read [repo-context.md](../.agents/rules/repo-context.md) (and [MEMORY.md](../MEMORY.md) when present) first for repository-specific variant rules, script ownership, external development/test repositories, and CI lint overrides.
- Canonical shared guidelines live in [AGENTS.md](../AGENTS.md), and cross-tool model routing, orchestration, and MCP efficiency rules live in [model-routing.md](../.agents/rules/model-routing.md).
- When asked to audit a script against its intended behaviour (or via `/audit`), follow [SKILL.md](../.agents/skills/script-audit/SKILL.md) strictly (Phases 0–4, then **STOP**; run Phase 5 only on an explicit `run phase 5` reply).

## Process, Change Integrity & Modular Progression

- Read the relevant files, `.agents/rules/repo-context.md`, `MEMORY.md`, and tests before editing; follow requested phases in order and stop at defined gates.
- Keep communication direct and technical (no pandering or persona prose), and sanitize all tracked docs (`[OWNER]/[REPO]` placeholders, no secrets or local machine paths).
- Scope edits strictly to the prompt: preserve public behaviour and deliberate prior decisions, avoid unrequested refactors or single-use helpers, and prefer correcting/reverting recent regressions at their root over adding workarounds.
- Work in small, modular stages and verify every claim with fresh command execution and exit-code checks.

## Bash Scripting

- Target Bash 4.x+ on Linux (Alpine, Debian/Ubuntu). Always use `#!/bin/bash` and `.bash` for new Bash scripts (unless `.agents/rules/repo-context.md` marks an upstream POSIX `#!/bin/sh` or legacy `.sh` file).
- Prefer `${BASH_SOURCE[0]}` over `$0`; always quote expansions (`"${var}"`); use `lowercase` for script-local variables and `UPPERCASE` only for exported environment/Make/Docker variables.
- Use `printf '%s'` for printing literal strings and `printf '%b'` for escape sequences. **Never use `echo`.**
- Avoid global `set -euo pipefail`; check exit codes explicitly per function/command and return actionable error messages.
- Validate modified scripts via `bash tools/dev/verify.bash` (`bash -n` / `sh -n`, `shellcheck -s bash` honoring `SHELLCHECK_OPTS="-e SC2034,SC1091"`, and `shfmt -d -bn -ci -sr -i 0` on `*.bash`; note CI `SHFMT_OPTS` omits `-bn`).
- Respect `.editorconfig` across all files (UTF-8, LF line endings, final newline, tabs for shell scripts and Makefiles, 2-space indentation for `.md`, `.json`, `.yml`, and `.yaml`).
- For Bash/shell questions, consult [mywiki.wooledge.org](https://mywiki.wooledge.org) or [BashFAQ](https://mywiki.wooledge.org/BashFAQ) first; cite verified links only.

## GitHub Workflows

- In reusable workflows, jobs that consume outputs from upstream jobs **must** include those producer jobs in their `needs` section to prevent null variables.
- Use current, pinned GitHub Actions versions and preserve `zizmor` security compliance.
- Track CLI-dispatched workflow runs via `gh run list` and `gh run watch` (as `gh workflow run` does not return a bare numeric run ID directly).

## GCC / Binutils / musl Toolchains

- **Check which repository variant is active (`config.mak` and repo name) before changing static linking or LTO flags:**
  - **`qbt-musl-cross-make` (fully static host toolchain, no LTO):** Host GCC/binutils (`-static --static`, `--disable-shared`, `--disable-plugins`, `--disable-lto` in `config.mak`) and `mold` (`+crt-static` in `litecross/Makefile`) are linked fully statically against musl. Because static musl-linked host binaries cannot dynamically load (`dlopen`) LTO plugins, do **not** use `-flto`, `-fuse-linker-plugin`, `--enable-lto`, `--enable-plugins`, `--enable-plugin`, or add any LTO settings.
  - **`musl-cross-make` (dynamic host toolchain with LTO plugin support):** Host GCC/binutils (`--enable-shared`, `--enable-lto`, `--enable-plugins`, `--enable-plugin`, without `-static --static` in `LINKER_FLAGS`) and `mold` (`-crt-static` in `litecross/Makefile`) keep host musl dynamic specifically so they can `dlopen` the LTO plugin. LTO and plugin flags are intentional here — do **not** force `-static` / `--static` onto host `LINKER_FLAGS` or disable LTO/plugins.
- Whenever creating static binaries (such as static toolchain binaries in `qbt-musl-cross-make` or static downstream targets), use `--static` (not `-static` alone). Using `-static` alone can cause link errors (such as missing POSIX threads).
- When working with `config.mak` (or `../config.mak`), load options from `help/gcc-configure-options.md` and `help/gcc-configure-options-recursive.md` (or `../gcc-configure-options*.md`) when present in the repository.
- The binutils gold linker is deprecated; use `ld=default` (`--enable-ld=default`) and `--disable-gold`.
- Only set linker options such as `LDFLAGS` when linking, **not** when building static libraries.
- GNU libtool redefines `-static`; to enforce static linking through libtool, use `--static` or `-Wl,-static` in `LDFLAGS` (optionally paired with `-static`).
- When building OpenSSL statically, do **not** pass `openssl -static` (it disables threads, PIE, and PIC). Use the appropriate flags for `-static-pie` binaries on musl/Alpine.
- Do **not** suggest glibc-only flags or glibcisms for musl targets.

## Debugging

- To debug static cross-compiled binaries with QEMU:
  Run `qemu -g <port> <binary>` (for example, `qemu -g 1234 ./qbt-nox-static`), then attach from another terminal with `gdb ./qbt-nox-static` (`target remote :1234`).

---

**References:**
- [mywiki.wooledge.org](https://mywiki.wooledge.org)
- [BashFAQ](https://mywiki.wooledge.org/BashFAQ)
