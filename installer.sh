#!/bin/bash

echo "Starting the installer..."

sudo cp coolscript.sh /usr/local/bin/coolscript
sudo chmod +x /usr/local/bin/coolscript
chmod +x *.coolscript uninstaller.sh 2>/dev/null

mkdir -p "$HOME/.config/micro/syntax"
cp prettyifyCoolscript.yaml "$HOME/.config/micro/syntax/coolscript.yaml"
sudo updatedb 2>/dev/null

echo "Installer finished, enjoy coolscript!"
echo "-----------------------------------"
echo "In addition to the installed files, the repo also contains multiple test scripts to learn coolscript."
