#!/bin/bash

read -rp "Are you sure you want to uninstall CoolScript? (y/n) " confirm
[[ "${confirm,,}" != "y" ]] && echo "Cancelled." && exit 0

echo "Starting the un-installation process"

pathToBin=$(locate -r '/bin/coolscript$')
[[ -z "$pathToBin" ]] && pathToBin=$(command -v coolscript)

pathToYaml=$(locate -r '/micro/syntax/coolscript.yaml$')
[[ -z "$pathToYaml" && -f "$HOME/.config/micro/syntax/coolscript.yaml" ]] && pathToYaml="$HOME/.config/micro/syntax/coolscript.yaml"

if [[ -n "$pathToBin" ]] && [[ -n "$pathToYaml" ]]; then
	sudo rm -f "$pathToBin"
	sudo rm -f "$pathToYaml"
	echo "Uninstall completed"
	
elif [[ -n "$pathToBin" ]]; then
	sudo rm -f "$pathToBin"
	echo "Removed: $pathToBin"
	echo "Could not find coolscript.yaml"

elif [[ -n "$pathToYaml" ]]; then
	sudo rm -f "$pathToYaml"
	echo "Removed: $pathToYaml"
	echo "Could not find coolscript"
else	
	echo "Could not find files, you may have removed them"
fi

if command -v mpg123 >/dev/null 2>&1; then
	read -rp "Also remove mpg123? (y/n) " removeMpg
	if [[ "${removeMpg,,}" == "y" ]]; then
		if command -v apt >/dev/null 2>&1; then
			sudo apt remove -y mpg123
		elif command -v dnf >/dev/null 2>&1; then
			sudo dnf remove -y mpg123
		elif command -v pacman >/dev/null 2>&1; then
			sudo pacman -R --noconfirm mpg123
		elif command -v zypper >/dev/null 2>&1; then
			sudo zypper remove -y mpg123
		elif command -v brew >/dev/null 2>&1; then
			brew uninstall mpg123
		fi
	fi
fi

sudo updatedb 2>/dev/null
