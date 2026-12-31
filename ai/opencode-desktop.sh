#!/usr/bin/env bash

set -euo pipefail

download_url='https://opencode.ai/update/api/latest/desktop/opencode/opencode-desktop-linux-amd64.deb'
model_config_file="$HOME/.config/debian-dots/opencode-model"
model_id='qwen2.5-coder:3b-opencode-16k'
config_dir="$HOME/.config/opencode"
config_file="$config_dir/opencode.json"
ollama_dropin='/etc/systemd/system/ollama.service.d/docker-bridge.conf'

if [ "$(dpkg --print-architecture)" != 'amd64' ]; then
    echo 'The linked OpenCode Desktop package is for amd64 Debian systems.' >&2
    exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
    echo 'curl is required to download OpenCode Desktop.' >&2
    exit 1
fi

if [ -r "$model_config_file" ]; then
    IFS= read -r model_id < "$model_config_file"
fi
model="ollama/${model_id}"

ollama_bind=$(sudo sed -n 's/^Environment="OLLAMA_HOST=\([^:]*\):11434"$/\1/p' "$ollama_dropin")
if [ -z "$ollama_bind" ]; then
    echo 'Could not find the Ollama address configured for Docker.' >&2
    exit 1
fi

download_dir=$(mktemp -d)
trap 'rm -rf "$download_dir"' EXIT
deb_file="$download_dir/opencode-desktop.deb"
curl --fail --location --show-error --silent "$download_url" -o "$deb_file"

package_name=$(dpkg-deb --field "$deb_file" Package)
package_version=$(dpkg-deb --field "$deb_file" Version)
installed_version=$(dpkg-query --show --showformat='${Version}' "$package_name" 2>/dev/null || true)
if [ "$installed_version" != "$package_version" ]; then
    sudo apt install -y "$deb_file"
else
    echo "OpenCode Desktop ${package_version} is already installed."
fi

# The previous setup used the terminal-only npm package. Remove that exact
# package so its ~/.local/bin/opencode cannot shadow the desktop installation.
if command -v npm >/dev/null 2>&1 \
    && npm list --global --depth=0 @opencode/cli >/dev/null 2>&1; then
    npm uninstall --global @opencode/cli
fi

mkdir -p "$config_dir"
if [ -f "$config_file" ] && [ ! -f "${config_file}.debian-dots.bak" ]; then
    cp -f "$config_file" "${config_file}.debian-dots.bak"
fi

python3 - "$config_file" "$model" "http://${ollama_bind}:11434/v1" <<'PY'
import json
import pathlib
import sys

config_path = pathlib.Path(sys.argv[1])
model = sys.argv[2]
ollama_url = sys.argv[3]

config = {}
if config_path.exists():
    with config_path.open(encoding="utf-8") as config_file:
        config = json.load(config_file)

config["$schema"] = "https://opencode.ai/config.json"
config["model"] = model
provider = config.setdefault("providers", {}).setdefault("ollama", {})
provider.setdefault("name", "Ollama")
provider.setdefault("settings", {})["baseURL"] = ollama_url
model_config = provider.setdefault("models", {}).setdefault(model, {})
model_config.setdefault("name", model)
model_config["limit"] = {"context": 16384, "output": 4096}

with config_path.open("w", encoding="utf-8") as config_file:
    json.dump(config, config_file, indent=2)
    config_file.write("\n")
PY

echo 'OpenCode Desktop is installed and configured for local Ollama.'
