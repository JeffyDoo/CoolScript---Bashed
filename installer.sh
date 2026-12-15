#!/bin/bash

echo "Starting the installer..."

sudo cp coolscript.sh /usr/local/bin/coolscript
sudo chmod +x /usr/local/bin/coolscript
chmod +x *.coolscript uninstaller.sh 2>/dev/null

if command -v apt >/dev/null 2>&1; then
	sudo apt update -qq && sudo apt install -y bc mpg123
elif command -v dnf >/dev/null 2>&1; then
	sudo dnf install -y bc mpg123
elif command -v pacman >/dev/null 2>&1; then
	sudo pacman -S --noconfirm bc mpg123
elif command -v zypper >/dev/null 2>&1; then
	sudo zypper install -y bc mpg123
elif command -v brew >/dev/null 2>&1; then
	brew install mpg123 coreutils
else 
	echo "Warning: Could not auto-install mpg123 or bc. Please install them manually for calculator and .mp3 sound support."
fi

mkdir -p "$HOME/.config/micro/syntax"
cp prettyifyCoolscript.yaml "$HOME/.config/micro/syntax/coolscript.yaml"
sudo updatedb 2>/dev/null

echo "Installer finished, enjoy coolscript!"
echo "-----------------------------------"
echo "In addition to the installed files, the repo also contains multiple test scripts to learn coolscript."
