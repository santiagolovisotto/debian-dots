#!/usr/bin/env bash

set -euo pipefail

sudo apt install -y ca-certificates curl gpg

sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
    | sudo gpg --dearmor --yes -o /etc/apt/keyrings/nodesource.gpg
sudo chmod a+r /etc/apt/keyrings/nodesource.gpg

sudo tee /etc/apt/sources.list.d/nodesource.sources >/dev/null <<EOF
Types: deb
URIs: https://deb.nodesource.com/node_24.x
Suites: nodistro
Components: main
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/nodesource.gpg
EOF

sudo apt update
sudo apt install -y nodejs

npm config set prefix "$HOME/.local"
export PATH="$HOME/.local/bin:$PATH"
npm install --global typescript @nestjs/cli

node --version
npm --version
tsc --version
nest --version
echo "Create a NestJS project with: nest new my-app"
