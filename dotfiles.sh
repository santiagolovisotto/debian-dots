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

# KDE file manager defaults for Sway
mkdir -p "$HOME/.config/xdg-desktop-portal"
cp -f xdg-desktop-portal/sway-portals.conf \
    "$HOME/.config/xdg-desktop-portal/sway-portals.conf"
mkdir -p "$HOME/.local/share/kio/servicemenus"
rm -f "$HOME/.local/share/kio/servicemenus/open-konsole-here.desktop" \
    "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
cp -f kio/servicemenus/open-foot-here.desktop \
    "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
chmod +x "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
kbuildsycoca6 --noincremental >/dev/null 2>&1
xdg-mime default org.kde.dolphin.desktop inode/directory
xdg-mime default org.kde.dolphin.desktop application/x-directory
xdg-mime default org.kde.okular.desktop application/pdf
xdg-mime default org.kde.okular.desktop application/x-pdf
sudo sed -i \
    '/^QT_QPA_PLATFORMTHEME=/d; /^QT_STYLE_OVERRIDE=/d' \
    /etc/environment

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
sudo apt purge -y konsole konsole-kpart dolphin-plugins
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
    --group 'Colors:View' \
    --key BackgroundNormal '20,22,24'
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group 'Colors:View' \
    --key BackgroundAlternate '29,31,34'
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group 'Colors:View' \
    --key ForegroundNormal '252,252,252'
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group 'Colors:View' \
    --key ForegroundInactive '161,169,177'
for group in 'Colors:Window' 'Colors:Header' 'Colors:Button' 'Colors:Tooltip' 'Colors:Complementary'; do
    kwriteconfig6 --file "$HOME/.config/kdeglobals" \
        --group "$group" \
        --key BackgroundNormal '32,35,38'
    kwriteconfig6 --file "$HOME/.config/kdeglobals" \
        --group "$group" \
        --key BackgroundAlternate '41,44,48'
    kwriteconfig6 --file "$HOME/.config/kdeglobals" \
        --group "$group" \
        --key ForegroundNormal '252,252,252'
    kwriteconfig6 --file "$HOME/.config/kdeglobals" \
        --group "$group" \
        --key ForegroundInactive '161,169,177'
done
kwriteconfig6 --file "$HOME/.config/kdeglobals" \
    --group KDE \
    --key widgetStyle Breeze
kwriteconfig6 --file "$HOME/.config/dolphinrc" \
    --group ContextMenu \
    --key ShowOpenTerminal false
