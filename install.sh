#!/bin/bash
set -e

name="rewind"

colors="
amber #fdba74
blue #93c5fd
mint #86efac
red #f87171
rose #fda4af
sky #7dd3fc
taupe #aba09c
violet #a5b4fc
"
inhex="#93c5fd"

is_hex() {
	[[ "$1" =~ ^([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$ ]]
}

is_root () {
	[ "$(id -u)" -eq 0 ]
}
if is_root; then
	target="/usr/local/share/icons/$name"
else
	target="$HOME/.local/share/icons/$name"
fi

remove() {
	if is_root ; then
		echo "WARNING: You are about to remove: $target"
		read -r -p "Type 'ok' to confirm: " confirm
		if [[ "$confirm" != "ok" ]]; then
			echo "Aborted."
			exit 1
		fi
	fi
	rm -rf "${target}"*
	echo "Done!"
	exit 0
}

usage() {
cat << EOF
Usage: $0 [option]

Options:

    -c [color|hex]  Colors folders by the given color.
                    Example: -c sky (or -c d4d4d4)
                    Named colors:
                    amber blue mint red rose sky taupe violet

    -e              Adds the edited icons for the new set.

    -f  --full      Adds the cursor themes.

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
			exit 1
		fi
		if is_hex "${1}" ; then
			colors+=$'\n'"custom #${1}"
			color="custom"
		elif echo "$colors" | grep -qw -- "${1}"; then
			color="${1,,}"
		else
			echo "Error: Invalid color name or hex code."
			exit 1
		fi
		shift
		;;
	-e|--ex)
		extra="true"
		shift
		;;
	-f|--full)
		full="true"
		shift
		;;
	-r|--rm)
		remove
		;;
	-h|--help)
		usage
		exit 0
		;;
	*)
		echo -e "Unrecognized option: $1\nTry -h for help."
		exit 1
		;;
	esac
done

echo "Installing in: $target"

mkdir -p "$target"
if [[ -n "$extra" ]]; then
	rsync -rl extra/ "$target/"
else
	rsync -rl scalable/ "$target/"
fi
rsync -rl symbolic/ "$target/"

pushd "$target/temps" > /dev/null
if [[ -n "$color" ]]; then
	outhex=$(awk -v c="$color" '$1==c {print $2}' <<< "$colors")
	sed -i "s/$inhex/$outhex/gI" *.svg
fi
rsync -rI ./ ../places/
rm -r ../temps
popd > /dev/null

gtk-update-icon-cache -f "$target"

if [[ -n "$full" ]]; then
 	pushd cursor > /dev/null
	tar -xf build.tar.xz
	rsync -rl build/ "${target%/$name}/"
	rm -r build
	popd > /dev/null
fi

if [[ "$XDG_CURRENT_DESKTOP" == *"GNOME"* ]]; then
	gsettings set org.gnome.desktop.interface icon-theme "$name"
	if [[ -n "$full" ]]; then
		current=$(gsettings get org.gnome.desktop.interface cursor-theme)	
		if [[ "${current//\'/}" != $name* ]]; then
			gsettings set org.gnome.desktop.interface cursor-theme "$name"
			gsettings set org.gnome.desktop.interface cursor-size 32
		fi
	fi
fi

echo "Done!"
exit 0
