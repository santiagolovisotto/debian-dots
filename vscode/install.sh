#!/usr/bin/env bash

set -euo pipefail

sudo apt install -y ca-certificates curl gpg

sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
    | sudo gpg --dearmor --yes -o /etc/apt/keyrings/microsoft.gpg
sudo chmod a+r /etc/apt/keyrings/microsoft.gpg

sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<'EOF'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64 arm64
Signed-By: /etc/apt/keyrings/microsoft.gpg
EOF

sudo apt update
sudo apt install -y code
code --install-extension rendinjast.amoled-black
code --install-extension be5invis.vscode-icontheme-nomo-dark
code --install-extension ms-azuretools.vscode-containers
