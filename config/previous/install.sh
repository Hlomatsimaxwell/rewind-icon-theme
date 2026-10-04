#!/bin/bash
#set -e

name=""

colors="
beryl #6ee7b7 #134e4a
rose #fda4af #7f1d1d
sky #7dd3fc #0c4a6e
tan #fed7aa #3F3413
violet #a5b4fc #2e1065
"
surface="#9cf"
shading="#036"

is_hex() {
	[[ "$1" =~ ^([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$ ]]
}

usage() {
cat << EOF
Usage: $0 [option]

Options:

    -c [color|hex]  Recolors folders by the given color.
                    Named colors: beryl rose sky tan violet
                    Example: -c sky (or -c FFF 000)

    -r  --rm        Removes the installed theme.

    -h  --help      Show this help.

EOF
}

while [[ $# -gt 0 ]]; do
    case "${1}" in
	-c|--color)
		shift
		if [[ $# -eq 0 ]]; then
			usage
			exit 0
		fi
		if is_hex "${1}" && is_hex "${2}"; then
			colors+=$'\n'"custom #${1} #${2}"
			color="custom"
			shift 2
		elif echo "$colors" | grep -qw -- "${1}"; then
			color="${1,,}"
			shift
		else
			echo "Error: Invalid color name or hex code pair."
			exit 1
		fi
		;;
	-r|--rm)
		remove
		;;
	-h|--help)
		usage
		exit 0
		;;
	*)
		echo "Error: Unrecognized option '$1'"
		echo -e "\nTry '$0 -h' for help."
		exit 1
		;;
	esac
done

mkdir -p try
cp -f temps/*.svg -t try
pushd try
if [[ -n "$color" ]]; then
	hex1=$(awk -v c="$color" '$1==c {print $2}' <<< "$colors")
	hex2=$(awk -v c="$color" '$1==c {print $3}' <<< "$colors")
	sed -i "s/$surface/$hex1/gI" *.svg
	sed -i "s/$shading/$hex2/gI" *.svg
fi
popd
exit 0
