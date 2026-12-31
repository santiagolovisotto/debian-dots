#!/usr/bin/env bash

set -euo pipefail

model='qwen2.5-coder:3b'
ollama_host='http://127.0.0.1:11434'
ollama_dropin='/etc/systemd/system/ollama.service.d/docker-bridge.conf'

if [ -r "$ollama_dropin" ]; then
    ollama_bind=$(sed -n 's/^Environment="OLLAMA_HOST=\([^"]*\)"$/\1/p' "$ollama_dropin")
    if [ -n "$ollama_bind" ]; then
        ollama_host="http://${ollama_bind}"
    fi
fi
export OLLAMA_HOST="$ollama_host"

if ! command -v ollama >/dev/null 2>&1; then
    curl -fsSL https://ollama.com/install.sh | sh
fi

sudo systemctl enable --now ollama

ollama_ready=false
for _ in {1..60}; do
    if curl --silent --fail "$ollama_host/api/tags" >/dev/null; then
        ollama_ready=true
        break
    fi
    sleep 1
done

if [ "$ollama_ready" != true ]; then
    echo 'Ollama did not become ready at http://127.0.0.1:11434.' >&2
    exit 1
fi

if ! ollama list | awk 'NR > 1 {print $1}' | grep -Fxq "$model"; then
    model_ready=false
    for attempt in {1..5}; do
        if ollama pull "$model"; then
            model_ready=true
            break
        fi

        if [ "$attempt" -lt 5 ]; then
            delay=$((attempt * 15))
            echo "Model download failed (attempt $attempt/5). Retrying in ${delay}s..." >&2
            sleep "$delay"
        fi
    done

    if [ "$model_ready" != true ]; then
        echo "Could not download $model after 5 attempts. Run this script again to retry." >&2
        exit 1
    fi
fi

pipx install 'ollama-commit==0.1.0'

echo 'Local commit helper is ready. Stage changes and run: aicommit'
