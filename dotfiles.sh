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

# Firefox
python3 firefox/configure.py

# Visual Studio Code
mkdir -p "$HOME/.config/Code/User"
cp -f vscode/settings.json "$HOME/.config/Code/User/settings.json"

# KDE file manager defaults for Sway
mkdir -p "$HOME/.config/xdg-desktop-portal"
cp -f xdg-desktop-portal/sway-portals.conf \
    "$HOME/.config/xdg-desktop-portal/sway-portals.conf"
mkdir -p "$HOME/.config/menus"
cp -f xdg/menus/applications.menu \
    "$HOME/.config/menus/applications.menu"
mkdir -p "$HOME/.local/share/kio/servicemenus"
rm -f "$HOME/.local/share/kio/servicemenus/open-konsole-here.desktop" \
    "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
cp -f kio/servicemenus/open-foot-here.desktop \
    "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
chmod +x "$HOME/.local/share/kio/servicemenus/open-foot-here.desktop"
xdg-mime default org.kde.dolphin.desktop inode/directory
xdg-mime default org.kde.dolphin.desktop application/x-directory
xdg-mime default org.kde.okular.desktop application/pdf
xdg-mime default org.kde.okular.desktop application/x-pdf
xdg-mime default micro.desktop text/plain
for mime_type in \
    application/zip application/x-zip application/x-zip-compressed \
    application/x-7z-compressed application/vnd.rar application/x-rar \
    application/x-rar-compressed application/x-tar application/gzip \
    application/x-gzip application/x-bzip2 application/x-xz \
    application/zstd application/x-compressed-tar; do
    xdg-mime default org.kde.ark.desktop "$mime_type"
done
for mime_type in \
    image/jpeg image/png image/gif image/webp image/bmp image/tiff \
    image/svg+xml image/avif image/heic; do
    xdg-mime default org.kde.gwenview.desktop "$mime_type"
done
for mime_type in \
    audio/mpeg audio/mp3 audio/x-mpeg audio/x-mpeg-3 audio/mpeg3 audio/x-mp3 \
    audio/flac audio/ogg audio/opus audio/wav audio/x-wav audio/aac audio/mp4 \
    video/mp4 video/x-matroska video/webm video/x-msvideo video/mpeg \
    video/quicktime video/x-flv video/x-ms-wmv video/ogg; do
    xdg-mime default vlc.desktop "$mime_type"
done
mkdir -p "$HOME/.local/share/applications"
cp -f applications/jellyfin.desktop \
    applications/open-webui.desktop "$HOME/.local/share/applications/"
if [ -f /usr/share/applications/firefox-esr.desktop ]; then
    if command -v xdg-settings >/dev/null 2>&1; then
        xdg-settings set default-web-browser firefox-esr.desktop || true
    fi
    if command -v xdg-mime >/dev/null 2>&1; then
        xdg-mime default firefox-esr.desktop \
            x-scheme-handler/http x-scheme-handler/https \
            text/html application/xhtml+xml
    fi
fi
cp -f /usr/share/applications/vlc.desktop \
    "$HOME/.local/share/applications/vlc.desktop"
sed -i \
    's|^Exec=.*|Exec=env QT_QPA_PLATFORM=xcb /usr/bin/vlc --intf qt --started-from-file %U|' \
    "$HOME/.local/share/applications/vlc.desktop"
mkdir -p "$HOME/.config/vlc"
if grep -q '^intf=' "$HOME/.config/vlc/vlcrc" 2>/dev/null; then
    sed -i 's/^intf=.*/intf=qt/' "$HOME/.config/vlc/vlcrc"
else
    printf '\nintf=qt\n' >> "$HOME/.config/vlc/vlcrc"
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    sudo update-desktop-database /usr/share/applications
    update-desktop-database "$HOME/.local/share/applications"
fi
kbuildsycoca6 --noincremental >/dev/null 2>&1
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
