---
name: script-audit
description: Use when asked to audit, bug-hunt, review, or verify a shell or repository script against its intended or documented behaviour, or when tempted to bundle defensive hardening, style refactors, or extra review rounds into a script bugfix pass.
---

# Bounded Script Bug Audit (`<target_script>`)

Audit `<target_script>` against its intended behaviour, fix only confirmed bugs, verify, document, then **STOP**.

- **Intended behaviour** = `<target_script>`'s `-h`/`--help` output, `README.md`, `.agents/rules/repo-context.md`, and existing tests. **Never** your opinion of how it should work.
- **Violating the letter of these phase bounds is violating their spirit.** Even if the prompt asks to "be thorough", "harden edge cases", "self-review", or "suggest follow-up refactors", execute **Phases 1–4 only** and withhold all speculative/hardening suggestions until an explicit `run phase 5` reply.

## Phase 1 — Audit (Read-Only, No Edits)

Read `<target_script>`, its `-h`/`--help` text, `README.md`, `.agents/rules/repo-context.md` (if present), and its existing test file (if present in this repo) **once**.
- If `.agents/rules/repo-context.md` states that `<target_script>`'s active development or test suite lives in an external repository, state that external location in one line before the table.

Produce a findings table, **max 10 rows**, ranked, using these **exact** columns:

| # | Severity | Function:line | Repro (exact command/input) | Expected | Actual |
|---|---|---|---|---|---|

**Severity (only these two qualify — never emit Medium, Low, or Info rows):**
- **Critical**: crash, data loss, wiped cache/state, wrong or broken build output, or a security issue reachable in normal use (not "attacker already has write access to the user's own dirs").
- **High**: a documented flag/mode/feature does not work as the help/README says.

**Validity gate:** A finding is valid **ONLY** if you state a concrete repro command/input and observed-vs-expected behaviour.
- **Not findings:** style, refactors, "defensive" or "hardening" checks, hypothetical inputs, undocumented platform wishes, re-validating values the script itself produced, or anything already guarded upstream.
- If fewer than 10 real findings exist, list fewer. **Zero is an acceptable result.**

**Required slot below the table — `Untested documented flags/modes`:**
- List (one line each, no fixes) every documented flag/mode that has no test exercising it in this repository (or one line stating no local test file exists for `<target_script>`).

Emit this Phase 1 output (external-repo line if applicable, findings table, and `Untested documented flags/modes`) at the end of Phase 1 before starting Phase 2/3 edits; if 0 findings exist, skip Phase 2 and `HEAD` repro checks, run Phase 3 suite/linter checks, emit the Phase 4 <=15-line closing reply, and STOP.

## Phase 2 — Fix (Only the Phase 1 Table)

- If `<target_script>` is untracked in git, copy its pre-Phase-2 bytes via `mktemp` before editing so Phase 3 can test against the original script.
- Fix each Phase 1 finding with the **smallest change** that makes its repro pass. Do **not** touch unrelated code, rename, reformat untouched lines, bundle extra fixes into one row, or add helpers used once.
- Do **not** look for new issues during this phase. If you notice one, append a one-line note to a `Deferred` list and move on without fixing it.
- Follow existing repository code style and conventions (`AGENTS.md`, `CLAUDE.md`, `.editorconfig`, `.agents/rules/repo-context.md`).

## Phase 3 — Verify (Exit Criteria; All Must Hold)

1. **Fail-on-`HEAD`, pass-on-fix proof:** Extract `git show HEAD:<target_script>` to a temporary file via `mktemp` (never overwrite `<target_script>` in place; if `<target_script>` is untracked, compare against its pre-Phase-2 copy). Prove each finding's test/repro **FAILS** against the original script and **PASSES** against the fixed one, then remove temporary files. Report each `HEAD: FAIL -> Fix: PASS` result.
  - **If a local test file/suite exists in this repo:** Add one regression test per finding to that test file and run the full test suite.
  - **If no local test suite exists in this repo:** Run a temporary standalone repro harness (asserting exit codes and output, then deleted) — do **not** scaffold a new test suite in the repository unprompted.
2. **Non-vacuous assertions:** Output-assertion helpers must also assert the exit code; no test may pass vacuously (for example, asserting variable/state mutations from a function run inside `$(...)`).
3. **Suite + linters green:** Full local test suite (if present) passes, and `bash -n <target_script>` (or `sh -n` if `.agents/rules/repo-context.md` marks an upstream POSIX `#!/bin/sh` script), `shellcheck -s bash` (using repo CI `SHELLCHECK_OPTS` when defined), and the repo's `shfmt` settings (`shfmt -d -ci -sr -i 0` default) report **zero issues**.

If any criterion fails, fix **only** what makes it fail. Do not start a new audit.

## Phase 4 — Document, Then STOP

- **Changelog (`changelog.md`):**
  - **If `changelog.md` exists in this repo:** Add one single-line entry per fix under the current version heading: `- <what was broken> -> <what it does now>`. No sub-bullets, no audit history, no unchanged features, no filler.
  - **If `changelog.md` does not exist in this repo:** Do **not** create `changelog.md` or write changelog entries into other docs.
- **Final reply (hard cap: max 15 lines total):**
  1. Findings fixed (`#`, one line each — or `None`).
  2. Phase 3 results (`HEAD` fail->pass count, test suite status, `bash -n` / `shellcheck` / `shfmt` status).
  3. `Deferred` list (one line each — or `None`).
- **Then STOP.** Do **not** re-review your own diff for new issues, do **not** output "post-release" or "follow-up" recommendations under another heading, and do **not** propose further rounds.

## Phase 5 — Optional, ONLY on Explicit `run phase 5`

Run **ONLY** if the user sends a follow-up reply containing the exact phrase `run phase 5` (never preemptively on the initial audit request).
- Speculative/hardening review: list up to 5 suggestions (risk, cost, recommendation). **List only, no edits**, until specific items are approved.

## Rationalization Counters & Red Flags

| Excuse | Reality |
|---|---|
| "The user asked for thorough hardening / follow-up ideas up front" | Phases 1–4 forbid speculative hardening and follow-up lists. Withhold them until an explicit `run phase 5` reply. |
| "I'll relabel Phase 5 ideas as 'Post-Release Follow-Ups'" | Renaming speculative suggestions still violates the Phase 4 STOP gate. |
| "This Medium / edge-case bug is worth including while I'm here" | Only Critical and High qualify for Phase 1/2. Put anything else noticed later in `Deferred` (one line, unfixed). |
| "I should self-review my diff before finishing" | Phase 3 tests + linters are the gate; diff self-review loops are explicitly banned. |
| "I'll write a detailed changelog section or create `changelog.md`" | Update `changelog.md` only if it already exists, strictly one line per fix (`broken -> fixed`). |
