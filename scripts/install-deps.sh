#!/usr/bin/env bash
set -euo pipefail

declare -A package=(
    [dtc]=device-tree-compiler
    [fdtoverlay]=device-tree-compiler
    [fdtget]=device-tree-compiler
    [grub-script-check]=grub-common
    [findmnt]=util-linux
    [sha256sum]=coreutils
    [readlink]=coreutils
    [mktemp]=coreutils
    [cmp]=diffutils
    [awk]=gawk
)

check_only=0
if [[ ${1:-} == --check ]]; then
    check_only=1
    shift
fi
tools=("$@")
((${#tools[@]})) || tools=("${!package[@]}")

missing=()
declare -A wanted=()
for tool in "${tools[@]}"; do
    command -v "$tool" >/dev/null && continue
    missing+=("$tool")
    wanted[${package[$tool]:?no package known for $tool}]=1
done
((${#missing[@]})) || exit 0

if ((check_only)); then
    printf 'Missing tools: %s\n' "${missing[*]}" >&2
    printf 'Install with: sudo apt install %s\n' "${!wanted[*]}" >&2
    exit 1
fi
if ((EUID == 0)); then
    apt-get install "${!wanted[@]}"
else
    sudo apt-get install "${!wanted[@]}"
fi
