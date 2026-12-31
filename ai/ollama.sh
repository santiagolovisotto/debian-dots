#!/usr/bin/env bash

set -euo pipefail

model_choices=(
    'qwen2.5-coder:3b'
    'qwen2.5-coder:7b'
    'qwen2.5-coder:14b'
)
model_aliases=(
    'qwen2.5-coder:3b-opencode-16k'
    'qwen2.5-coder:7b-opencode-16k'
    'qwen2.5-coder:14b-opencode-16k'
    'qwen3:8b-opencode-16k'
)
model_choices+=( 'qwen3:8b' )
selected_models=()
selected_base_models=()
model_config_dir="$HOME/.config/debian-dots"
aicommit_model_file="$model_config_dir/aicommit-model"
opencode_model_file="$model_config_dir/opencode-model"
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
  1) Qwen2.5-Coder 3B — 1,9 GB; rápido y liviano
  2) Qwen2.5-Coder 7B — 4,7 GB; equilibrio entre calidad y velocidad
  3) Qwen2.5-Coder 14B — 9 GB; mejor razonamiento, más lento
  4) Qwen3 8B          — 5,2 GB; mejor seguimiento de instrucciones y herramientas
Se preparan variantes con 16K de contexto. El primero queda como predeterminado
de OpenCode y aicommit. Para probar herramientas, recomiendo 4.
EOF
read -r -p 'Modelos [4]: ' model_selection
model_selection=${model_selection:-4}
IFS=',' read -r -a model_numbers <<< "$model_selection"

for model_number in "${model_numbers[@]}"; do
    model_number=${model_number//[[:space:]]/}
    case "$model_number" in
        1|2|3|4)
            selected_alias=${model_aliases[$((model_number - 1))]}
            if [[ ! " ${selected_models[*]} " == *" ${selected_alias} "* ]]; then
                selected_models+=("$selected_alias")
                selected_base_models+=("${model_choices[$((model_number - 1))]}")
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

for index in "${!selected_models[@]}"; do
    model=${selected_base_models[$index]}
    alias_model=${selected_models[$index]}
    if ! ollama list | awk 'NR > 1 {print $1}' | grep -Fxq "$model"; then
        model_ready=false
        for attempt in {1..5}; do
            if ollama pull "$model"; then
                model_ready=true
                break
            fi
            if [ "$attempt" -lt 5 ]; then
                delay=$((attempt * 15))
                echo "Falló la descarga (intento $attempt/5). Reintento en ${delay}s..." >&2
                sleep "$delay"
            fi
        done
        if [ "$model_ready" != true ]; then
            echo "No se pudo descargar $model después de 5 intentos." >&2
            exit 1
        fi
    else
        echo "$model ya está descargado."
    fi

    modelfile=$(mktemp)
    printf 'FROM %s\nPARAMETER num_ctx 16384\n' "$model" > "$modelfile"
    ollama create "$alias_model" -f "$modelfile"
    rm -f "$modelfile"
done

pipx install 'ollama-commit==0.1.0'

installed_models=()
mapfile -t installed_models < <(ollama list | awk 'NR > 1 {print $1}')
if [ "${#installed_models[@]}" -eq 0 ]; then
    echo 'Ollama no muestra modelos instalados.' >&2
    exit 1
fi

echo
echo 'Modelos que Ollama tiene instalados:'
ollama list
echo
echo 'Elegí el modelo para aicommit:'
for index in "${!installed_models[@]}"; do
    printf '  %d) %s\n' "$((index + 1))" "${installed_models[$index]}"
done

default_model_index=1
for index in "${!installed_models[@]}"; do
    if [ "${installed_models[$index]}" = "${selected_models[0]}" ]; then
        default_model_index=$((index + 1))
        break
    fi
done
read -r -p "Modelo para aicommit [$default_model_index]: " aicommit_choice
aicommit_choice=${aicommit_choice:-$default_model_index}
if ! [[ "$aicommit_choice" =~ ^[0-9]+$ ]] || [ "$aicommit_choice" -lt 1 ] || [ "$aicommit_choice" -gt "${#installed_models[@]}" ]; then
    echo 'La opción para aicommit no es válida.' >&2
    exit 1
fi
aicommit_model=${installed_models[$((aicommit_choice - 1))]}

echo
echo 'Elegí el modelo para OpenCode:'
for index in "${!installed_models[@]}"; do
    printf '  %d) %s\n' "$((index + 1))" "${installed_models[$index]}"
done
read -r -p "Modelo para OpenCode [$default_model_index]: " opencode_choice
opencode_choice=${opencode_choice:-$default_model_index}
if ! [[ "$opencode_choice" =~ ^[0-9]+$ ]] || [ "$opencode_choice" -lt 1 ] || [ "$opencode_choice" -gt "${#installed_models[@]}" ]; then
    echo 'La opción para OpenCode no es válida.' >&2
    exit 1
fi
opencode_model=${installed_models[$((opencode_choice - 1))]}

mkdir -p "$model_config_dir"
printf '%s\n' "$aicommit_model" > "$aicommit_model_file"
printf '%s\n' "$opencode_model" > "$opencode_model_file"
opencode_config="$HOME/.config/opencode/opencode.json"
if [ -f "$opencode_config" ]; then
    python3 - "$opencode_config" "$opencode_model" <<'PY'
import json
import pathlib
import sys

config_path = pathlib.Path(sys.argv[1])
with config_path.open(encoding="utf-8") as config_file:
    config = json.load(config_file)
model_id = sys.argv[2]
config["model"] = f"ollama/{model_id}"
provider = config.setdefault("providers", {}).setdefault("ollama", {})
if model_id.endswith("-opencode-16k"):
    model = provider.setdefault("models", {}).setdefault(model_id, {})
    model.setdefault("name", model_id)
    model["limit"] = {"context": 16384, "output": 4096}
with config_path.open("w", encoding="utf-8") as config_file:
    json.dump(config, config_file, indent=2)
    config_file.write("\n")
PY
fi

echo "aicommit usará $aicommit_model; OpenCode usará $opencode_model."
echo 'Local commit helper is ready. Stage changes and run: aicommit'
