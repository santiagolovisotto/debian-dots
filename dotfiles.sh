#!/usr/bin/env bash

# General use
mkdir -p "$HOME/Documents" \
    "$HOME/Downloads" \
    "$HOME/Music" \
    "$HOME/Pictures" \
    "$HOME/Videos"

# Window manager and terminal
mkdir -p "$HOME/.config/sway"
cp sway/* "$HOME/.config/sway/"
touch "$HOME/.config/sway/outputs" \
    "$HOME/.config/sway/workspaces" \
    "$HOME/.config/sway/noctalia"

mkdir -p "$HOME/.config/foot"
cp foot/* "$HOME/.config/foot/"

# Bash
cp -f bash/.bashrc "$HOME/.bashrc"
cp -f bash/.bash_profile "$HOME/.bash_profile"
hash -r

# Visual Studio Code
mkdir -p "$HOME/.config/Code/User"
cp -f vscode/settings.json "$HOME/.config/Code/User/settings.json"

# Wallpapers
mkdir -p "$HOME/Pictures/wallpapers"
cp -r wallpapers/* "$HOME/Pictures/wallpapers/"

# Noctalia
killall noctalia 2>/dev/null
mkdir -p "$HOME/.local/state/noctalia"
cp noctalia/settings.toml "$HOME/.local/state/noctalia/settings.toml"

if pgrep -x "sway" > /dev/null; then
    noctalia &>/dev/null &
fi

# Dolphin
sudo rm -f /usr/share/kio/servicemenus/open-foot-here.desktop
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group General \
    --key TerminalApplication foot
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group General \
    --key TerminalService foot.desktop
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group General \
    --key ColorScheme BreezeDark
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group KDE \
    --key widgetStyle Breeze
kwriteconfig6 --file "$HOME/.config/dolphinrc" \
    --group ContextMenu \
    --key ShowOpenTerminal true
