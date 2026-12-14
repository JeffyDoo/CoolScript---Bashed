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

sudo updatedb 2>/dev/null
