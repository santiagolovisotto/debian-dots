#!/usr/bin/env bash

set -euo pipefail

model_choices=(
    'qwen2.5-coder:3b'
    'qwen2.5-coder:7b'
    'qwen2.5-coder:14b'
)
selected_models=()
model_config_dir="$HOME/.config/debian-dots"
model_config_file="$model_config_dir/ollama-model"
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

cat <<'EOF'

Elegí uno o varios modelos para descargar (separalos con coma):
  1) Qwen2.5-Coder 3B  — 1,9 GB, 32K de contexto; rápido y liviano
  2) Qwen2.5-Coder 7B  — 4,7 GB, 32K de contexto; recomendado para esta PC
  3) Qwen2.5-Coder 14B — 9 GB, 32K de contexto; mejor razonamiento, más lento
El primero elegido será el predeterminado de OpenCode y aicommit.
EOF
read -r -p 'Modelos [2]: ' model_selection
model_selection=${model_selection:-2}
IFS=',' read -r -a model_numbers <<< "$model_selection"

for model_number in "${model_numbers[@]}"; do
    model_number=${model_number//[[:space:]]/}
    case "$model_number" in
        1|2|3)
            selected_model=${model_choices[$((model_number - 1))]}
            if [[ ! " ${selected_models[*]} " == *" ${selected_model} "* ]]; then
                selected_models+=("$selected_model")
            fi
            ;;
        *)
            echo "Opción de modelo desconocida: $model_number" >&2
            exit 1
            ;;
    esac
done

if [ "${#selected_models[@]}" -eq 0 ]; then
    echo 'Elegí al menos un modelo.' >&2
    exit 1
fi

for model in "${selected_models[@]}"; do
    if ollama list | awk 'NR > 1 {print $1}' | grep -Fxq "$model"; then
        echo "$model ya está descargado."
        continue
    fi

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
done

mkdir -p "$model_config_dir"
printf '%s\n' "${selected_models[0]}" > "$model_config_file"
opencode_config="$HOME/.config/opencode/opencode.json"
if [ -f "$opencode_config" ]; then
    python3 - "$opencode_config" "ollama/${selected_models[0]}" <<'PY'
import json
import pathlib
import sys

config_path = pathlib.Path(sys.argv[1])
with config_path.open(encoding="utf-8") as config_file:
    config = json.load(config_file)
config["model"] = sys.argv[2]
with config_path.open("w", encoding="utf-8") as config_file:
    json.dump(config, config_file, indent=2)
    config_file.write("\n")
PY
fi

pipx install 'ollama-commit==0.1.0'

echo 'Local commit helper is ready. Stage changes and run: aicommit'
