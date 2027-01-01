#!/usr/bin/env bash

set -e

sudo sed -i '/^deb cdrom:/s/^/#/' /etc/apt/sources.list

if ! dpkg --print-foreign-architectures | grep -Fxq i386; then
    sudo dpkg --add-architecture i386
fi
sudo apt update

sudo apt install -y \
    git \
    curl \
    wget \
    unzip \
    zip \
    micro \
    ripgrep \
    fd-find \
    fzf \
    pipx \
    wl-clipboard \
    foot \
    xwayland \
    kew \
    sway \
    autotiling \
    fonts-jetbrains-mono \
    nwg-displays \
    swappy \
    grim \
    slurp \
    brightnessctl \
    zoxide \
    build-essential \
    dkms \
    linux-headers-amd64 \
    network-manager \
    network-manager-gnome \
    libglib2.0-bin \
    udiskie \
    gir1.2-nm-1.0 \
    gir1.2-nma-1.0 \
    udisks2 \
    wpasupplicant \
    bluez \
    bluez-tools \
    blueman \
    power-profiles-daemon \
    upower \
    pipewire-audio \
    wireplumber \
    pipewire-pulse \
    pavucontrol \
    dolphin \
    kio-extras \
    breeze \
    kde-style-breeze \
    plasma-integration \
    xdg-desktop-portal-kde \
    xdg-desktop-portal-gtk \
    xdg-utils \
    desktop-file-utils \
    libkf6config-bin \
    okular \
    ark \
    gwenview \
    7zip \
    qt6-image-formats-plugins \
    xdg-desktop-portal-wlr \
    polkit-kde-agent-1 \
    libwebp7 \
    librsvg2-common \
    gsettings-desktop-schemas \
    cups \
    cups-client \
    cups-bsd \
    gtklp \
    vlc \
    vlc-plugin-qt \
    libc6:i386 \
    lame \
    unrar-free \
    bzip2 \
    bzip3 \
    python3 \
    firefox-esr


sudo systemctl enable --now udisks2

sudo apt purge -y gnome-keyring seahorse
sudo apt autoremove -y
sudo apt autoclean

for file in /etc/pam.d/login /etc/pam.d/passwd /etc/pam.d/gdm-password /etc/pam.d/lightdm; do
    if [ -f "$file" ]; then
        sudo sed -i '/pam_gnome_keyring\.so/s/^/#/' "$file"
    fi
done
