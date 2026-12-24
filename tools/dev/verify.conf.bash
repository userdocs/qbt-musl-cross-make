#!/bin/bash
#
# Verification gates for this repository, sourced by tools/dev/verify.bash.
# Each gate is a gate_<name> function that runs from the repository root in its own subshell;
# its exit code is the result and its output goes to the gate's log.
#
# shellcheck disable=SC2034

gates_default=(syntax shellcheck shfmt)
gates_optional=(zizmor) # Workflow security audit: runs when named and zizmor is installed

error_pattern='^ERROR|: error|: line [0-9]+: |^[+-]{3} |^In .* line |SC[0-9]+ \((error|warning)\)|(error|warning|help)\['
summary_pattern=''

# NUL-separated tracked and new .bash scripts; fails when there are none so shfmt cannot pass on nothing
bash_files() {
	local file found=1
	while IFS= read -r -d '' file; do
		[[ -f ${file} ]] || continue
		printf '%s\0' "${file}"
		found=0
	done < <(git ls-files -z -co --exclude-standard -- '*.bash')
	return "${found}"
}

# NUL-separated tracked and new Bash scripts (.bash and non-upstream .sh; excludes upstream POSIX cowpatch.sh)
shellcheck_files() {
	local file found=1
	while IFS= read -r -d '' file; do
		[[ -f ${file} && ${file} != "cowpatch.sh" ]] || continue
		printf '%s\0' "${file}"
		found=0
	done < <(git ls-files -z -co --exclude-standard -- '*.bash' '*.sh')
	return "${found}"
}

gate_syntax() {
	if [[ -f cowpatch.sh ]]; then
		sh -n cowpatch.sh || return 1
	fi
	set -o pipefail
	shellcheck_files | xargs -0 -n 1 bash -n
}

gate_shellcheck() {
	set -o pipefail
	shellcheck_files | xargs -0 -n 1 -P 4 shellcheck -s bash --severity=warning -e SC2034,SC1091
}

gate_shfmt() {
	set -o pipefail
	bash_files | xargs -0 shfmt -d -bn -ci -sr -i 0
}

gate_zizmor() {
	if ! command -v zizmor > /dev/null 2>&1; then
		printf 'ERROR: zizmor not found in PATH\n' >&2
		return 1
	fi
	zizmor .github/workflows
}
