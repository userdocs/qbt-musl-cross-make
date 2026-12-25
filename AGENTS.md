# Shared Repository Guidelines

## Repository-Specific Context

- Always read [repo-context.md](.agents/rules/repo-context.md) (and `MEMORY.md` when present) before starting work. Every repository using these shared guidelines keeps its repository context, build-mode variant rules, external development/test repositories, and local CI overrides in `.agents/rules/repo-context.md`.
- Follow [model-routing.md](.agents/rules/model-routing.md) for Claude Code and Gemini/Antigravity subagent routing, escalation, output discipline, and efficient use of available MCP tools.

## Process, Change Integrity & Modular Progression

- **Process discipline**: Read the target files, `.agents/rules/repo-context.md`, `MEMORY.md` (if present), and existing tests before editing. Follow workflow phases and checkpoints in order; stop at defined boundaries instead of expanding scope.
- **Direct communication & sanitization**: Focus strictly on the problem, solution, and verified outcome — no pandering, filler, or persona prose. Never include secrets, tokens, personal information, or local machine paths in tracked docs (`MEMORY.md`, `changelog.md`, comments); use `[OWNER]/[REPO]` placeholders when needed.
- **Integrity of changes**: Implement only what the prompt requests. Preserve existing public behaviour, deliberate prior decisions, and surrounding code; do not bundle unrequested refactors, defensive bloat, or single-use helpers. When fixing a recent regression, prefer correcting or partially reverting the introducing change at its root over layering workarounds on top.
- **Modular progression**: Advance multi-part changes in small, self-contained stages with clear boundaries, verifying each stage before starting the next so every step remains reviewable and working.
- **Verification before claims**: Never state that code, tests, or linters pass without running the commands in the current session and confirming exit codes and output directly.

## Bash Scripting

- Target Bash 4.x+ on Linux (Alpine, Debian/Ubuntu). Always use `#!/bin/bash` and `.bash` for new Bash scripts (unless `.agents/rules/repo-context.md` marks an upstream POSIX `#!/bin/sh` or legacy `.sh` script).
- Prefer `${BASH_SOURCE[0]}` over `$0` for script path and sourcing detection; always quote expansions (`"${var}"`); use `lowercase` for script-local variables and `UPPERCASE` only for exported environment/Make/Docker variables.
- Use `printf '%s'` for printing literal strings and `printf '%b'` for escape sequences. **Never use `echo`.**
- Avoid global `set -euo pipefail`; check exit codes explicitly per command or function with actionable error messages, and prefer Bash built-ins over unnecessary external forks where readability holds.
- Comment non-obvious changes and logic concisely and follow the [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html).
- Validate modified scripts via `bash tools/dev/verify.bash` (`bash -n` / `sh -n`, `shellcheck -s bash` honoring repo `SHELLCHECK_OPTS`, and `shfmt` honoring repo `.editorconfig` and `SHFMT_OPTS`).
- Respect `.editorconfig` across all files (UTF-8, LF line endings, trimmed trailing whitespace, final newline, tabs for shell scripts and Makefiles, 2-space indentation for `.md`, `.json`, `.yml`, and `.yaml`).
- For Bash/shell questions, consult [mywiki.wooledge.org](https://mywiki.wooledge.org) or [BashFAQ](https://mywiki.wooledge.org/BashFAQ) first; cite verified links only.

## Script Bug Audits

- When asked to audit, bug-hunt, review, or verify a script against its intended behaviour, load and follow [SKILL.md](.agents/skills/script-audit/SKILL.md) strictly (Phases 0–4, then **STOP**; Phase 5 runs only on an explicit `run phase 5` reply).

## GitHub Workflows

- In reusable workflows, jobs that consume outputs from upstream jobs **must** include those producer jobs in their `needs` section to prevent null variables.
- Use current, pinned GitHub Actions versions and satisfy workflow security checks (`zizmor`).
- Track CLI-triggered workflow runs via `gh run list` and `gh run watch` (extracting the run ID from the run URL or `gh run list`, as `gh workflow run` does not return a bare numeric ID directly).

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
