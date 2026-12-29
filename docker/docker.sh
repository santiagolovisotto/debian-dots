#!/usr/bin/env bash

set -euo pipefail

. /etc/os-release

if [ "$ID" != "debian" ] || [ -z "$VERSION_CODENAME" ]; then
    echo "Docker setup requires Debian with VERSION_CODENAME set."
    exit 1
fi

sudo apt update
sudo apt install -y ca-certificates curl

sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg \
    -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $VERSION_CODENAME
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt update
sudo apt install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

docker compose version
sudo systemctl enable --now docker

INSTALL_USER="${SUDO_USER:-${USER:-}}"
if [ -z "$INSTALL_USER" ]; then
    echo "Could not determine which user should be added to the docker group."
    exit 1
fi

sudo usermod -aG docker "$INSTALL_USER"

echo "Docker is installed. Log out and back in to use it without sudo."
