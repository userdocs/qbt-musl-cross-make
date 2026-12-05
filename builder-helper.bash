#!/bin/bash

color_red="\e[31m" color_red_light="\e[91m"
color_green="\e[32m" color_green_light="\e[92m"
color_yellow="\e[33m" color_yellow_light="\e[93m"
color_blue="\e[34m" color_blue_light="\e[94m"
color_magenta="\e[35m" color_magenta_light="\e[95m"
color_cyan="\e[36m" color_cyan_light="\e[96m"
text_bold="\e[1m" text_dim="\e[2m" text_underlined="\e[4m" text_blink="\e[5m" text_newline="\n"
color_end="\e[0m"

[[ -f triples.json ]] || {
	printf '\n%b\n\n' "${color_red} Error:${color_end} ${color_blue_light}triples.json${color_end} is missing?"
	exit 1
}

[[ -f config.mak ]] || {
	printf '\n%b\n\n' "${color_red} Error:${color_end} ${color_blue_light}config.mak${color_end} is missing?"
	exit 1
}

target="${1:-${target:-}}"

# Create indexed array of target triple names from triples.json
readarray -t arch_array < <(jq -r '.arch_type[].name' triples.json)

if [[ -z ${1:-} && -z $target ]]; then
	printf '\n%b\n' " ${color_cyan}./builder-helper.bash${color_end} ${color_yellow}target${color_end}"
	printf '\n%b\n\n' " ${text_underlined}Available targets:${color_end}"

	# Display the architectures
	for arch in "${arch_array[@]}"; do
		printf ' %b\n' " ${color_yellow}$arch${color_end}"
	done

	printf '\n'
	exit 0
fi

# Check if $target is set and matches a value in arch_array
if [[ -n $target ]]; then
	target_found=false
	for arch in "${arch_array[@]}"; do
		if [[ $target == "$arch" ]]; then
			target_found=true
			break
		fi
	done

	if [[ $target_found == false ]]; then
		printf '\n%b\n\n' "${color_red} Error:${color_end} target ${color_yellow}$target${color_end} does not match an architecture in triples.json"
		exit 1
	fi
fi

target_config=$(jq -r --arg arch "${target}" '.arch_type[] | select(.name == $arch) | .arch_config' triples.json)

if [[ -z $target_config || $target_config == "null" ]]; then
	printf '\n%b\n\n' "${color_red} Error:${color_end} Architecture ${color_yellow}${target}${color_end} config is null?"
	exit 1
fi

# Detect static (qbt-musl-cross-make) vs dynamic LTO-plugin (musl-cross-make) mode from config.mak
if grep -Eq '^[[:space:]]*[^#]*(--disable-lto([[:space:]"\\]|$)|(^|[[:space:]"=])--?static([[:space:]"\\]|$))' config.mak; then
	build_mode="static (no LTO)"
	extra_unwind_pkg=" llvm-libunwind-static"
	extra_zlib_pkg=" zlib-static"
else
	build_mode="dynamic (LTO plugin)"
	extra_unwind_pkg=""
	extra_zlib_pkg=""
fi

printf '\n%b\n' " ${color_green}target:${color_end} ${color_yellow}${target}${color_end}"
printf '%b\n' " ${color_green}mode:${color_end}   ${color_cyan}${build_mode}${color_end}"
printf '%b\n\n' " ${color_green}config:${color_end} ${color_blue_light}${target_config}${color_end}"

host_arch="$(uname -m)"
case "${host_arch}" in
	"x86_64")
		docker_platform="amd64"
		;;
	"aarch64" | "arm64" | "")
		docker_platform="arm64"
		;;
	*)
		printf '%b\n' "Unsupported build host: ${host_arch}"
		exit 1
		;;
esac

threads="$(nproc)"

printf '%b\n\n' " ${text_dim}${text_underlined}These are the target specific commands you can run manually:${color_end}"

printf '%s\n\n' " sed -i \"s|^GCC_CONFIG_FOR_TARGET +=.*|GCC_CONFIG_FOR_TARGET += ${target_config}|\" config.mak"
printf '%s\n\n' " docker run --platform=linux/${docker_platform} -w /root -v \"$(pwd)\":/root alpine:edge"
printf '%s\n' " apk add -u --no-cache autoconf automake bash bison build-base cargo \\"
printf '%s\n' " curl findutils flex git libarchive-tools libtool linux-headers${extra_unwind_pkg} \\"
printf '%s\n\n' " musl-dev patch perl pkgconf rsync rust tar texinfo xz zip zlib-dev${extra_zlib_pkg}"
printf '%s\n\n' " make -j${threads} install TARGET=\"${target}\" OUTPUT=\"build/${target}\" | tee ${target}-build.log"
printf '%s\n' ' cd "build"'
printf '%s\n\n' " XZ_OPT=-9T0 tar -cvJf ${target}.tar.xz ${target}/"

printf '%b\n\n' " ${text_dim}${text_underlined}Or do this command to have them done for you:${color_end}"
printf '%b\n\n' " ${color_magenta}./builder-helper.bash${color_end} ${color_yellow}${target}${color_end} ${color_green}build${color_end}"

if [[ ${2:-} == "build" ]]; then
	sed -i "s|^GCC_CONFIG_FOR_TARGET +=.*|GCC_CONFIG_FOR_TARGET += ${target_config}|" config.mak
	docker run --platform=linux/${docker_platform} -w /root -v "$(pwd)":/root alpine:edge /bin/sh -c "
		apk update && \
		apk add -u --no-cache autoconf automake bash bison build-base cargo \
			curl findutils flex git libarchive-tools libtool linux-headers${extra_unwind_pkg} \
			musl-dev patch perl pkgconf rsync rust tar texinfo xz zip zlib-dev${extra_zlib_pkg} && \
		git config --global --add safe.directory '*' && \
		make -j${threads} install TARGET=\"${target}\" OUTPUT=\"/root/build/${target}\" | tee ${target}-build.log && \
		cd \"build\" && \
		XZ_OPT=-9T0 tar -cvJf ${target}.tar.xz ${target}/"
fi
