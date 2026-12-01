# Shared Repository Guidelines

## Repository-Specific Context

- Always read [repo-context.md](.agents/rules/repo-context.md) before starting work. Every repository using these shared guidelines keeps its repository-unique layout, external development/test repositories, and local CI overrides in `.agents/rules/repo-context.md`.

## Bash Scripting

- Always use `#!/bin/bash` as the shebang for project scripts (unless `.agents/rules/repo-context.md` marks an upstream POSIX `#!/bin/sh` file).
- Use `printf '%s'` for printing literal strings and `printf '%b'` for escape sequences. **Avoid using `echo`.**
- Comment code to explain non-obvious changes and logic.
- Validate modified Bash scripts with `bash -n`, `shellcheck -s bash` (honoring repo CI `SHELLCHECK_OPTS` if defined), and `shfmt -ci -sr -i 0` (honoring repo `.editorconfig` and `SHFMT_OPTS`).
- Respect `.editorconfig` across all files (UTF-8, LF line endings, final newline, tabs for shell scripts, 2-space indentation for `.md`, `.json`, `.yml`, and `.yaml`).
- For Bash/shell questions, consult [mywiki.wooledge.org](https://mywiki.wooledge.org) or [BashFAQ](https://mywiki.wooledge.org/BashFAQ) first. **Provide a source link when possible.**

## Script Bug Audits

- When asked to audit, bug-hunt, or verify a script against its intended behaviour, load and follow [SKILL.md](.agents/skills/script-audit/SKILL.md) strictly (Phases 1–4, then STOP; Phase 5 runs only on an explicit `run phase 5` reply).

## GitHub Workflows

- In reusable workflows, jobs that consume outputs from other jobs **must** include those producer jobs in their `needs` section to prevent null variables.
- Do not use outdated GitHub Actions in workflow code.
- The `gh` CLI cannot return the run ID directly from `gh workflow run`; list runs afterward (`gh run list`) and extract the ID.

## GCC / Binutils / Static musl Toolchains

- Only use `--static` (not `-static` alone) to create static toolchain binaries. Using `-static` alone can cause link errors (such as missing POSIX threads).
- When working with `config.mak` (or `../config.mak`), load options from `gcc-configure-options.md` and `gcc-configure-options-recursive.md` when present in the repository.
- The binutils gold linker is deprecated; use `ld=default` and `--disable-gold`.
- For fully static toolchains linked against musl:
  - Do **not** use `-flto` or `-fuse-linker-plugin` (LTO plugins require dynamic loading, which a static musl-linked GCC cannot load).
  - Do **not** add any LTO settings.
- Only set linker options such as `LDFLAGS` when linking, **not** when building static libraries.
- GNU libtool redefines `-static`; to enforce static linking through libtool, use `--static` or `-Wl,-static` in `LDFLAGS` (optionally paired with `-static`).
- When building OpenSSL statically, do **not** pass `openssl -static` (it disables threads, PIE, and PIC). Use the appropriate flags for `-static-pie` binaries on musl/Alpine.
- Do **not** suggest glibc-only flags or glibcisms for musl targets.

## Debugging

- To debug static cross-compiled binaries with QEMU:
  Run `qemu -g <port> <binary>` (for example, `qemu -g 1234 ./qbt-nox-static`), then attach from another terminal with `gdb ./qbt-nox-static`.

---

**References:**
- [mywiki.wooledge.org](https://mywiki.wooledge.org)
- [BashFAQ](https://mywiki.wooledge.org/BashFAQ)
