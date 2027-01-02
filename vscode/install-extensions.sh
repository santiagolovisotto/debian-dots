#!/usr/bin/env bash

set -euo pipefail

if ! command -v code >/dev/null 2>&1; then
    echo "Instalá VS Code antes de instalar las extensiones." >&2
    exit 1
fi

while IFS= read -r extension || [[ -n "$extension" ]]; do
    [[ -z "$extension" || "$extension" == \#* ]] && continue
    code --install-extension "$extension"
done < "$(dirname "$0")/extensions.txt"
