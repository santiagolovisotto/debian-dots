#!/usr/bin/env bash

set -euo pipefail

container_name='open-webui'
image='ghcr.io/open-webui/open-webui:v0.14.3'
host_port='3001'
config_version='chat-files-v5-language-study'
config_label="debian-dots.open-webui-config=${config_version}"

if ! command -v docker >/dev/null 2>&1; then
    echo 'Docker is required before installing Open WebUI.' >&2
    exit 1
fi

sudo systemctl enable --now docker
sudo docker pull "$image"

# Let the container reach host Ollama through Docker's private bridge only.
ollama_gateway=$(sudo docker network inspect bridge \
    --format '{{(index .IPAM.Config 0).Gateway}}')
if [ -z "$ollama_gateway" ]; then
    echo 'Could not determine the Docker bridge gateway for Ollama.' >&2
    exit 1
fi

ollama_dropin='/etc/systemd/system/ollama.service.d/docker-bridge.conf'
expected_dropin=$(printf '[Service]\nEnvironment="OLLAMA_HOST=%s:11434"' "$ollama_gateway")
if [ "$(sudo cat "$ollama_dropin" 2>/dev/null || true)" != "$expected_dropin" ]; then
    sudo install -d -m 0755 /etc/systemd/system/ollama.service.d
    sudo tee "$ollama_dropin" >/dev/null <<EOF
[Service]
Environment="OLLAMA_HOST=${ollama_gateway}:11434"
EOF
    sudo systemctl daemon-reload
    sudo systemctl restart ollama
fi

image_id=$(sudo docker image inspect --format '{{.Id}}' "$image")
container_image_id=''
container_config_label=''
if sudo docker container inspect "$container_name" >/dev/null 2>&1; then
    container_image_id=$(sudo docker container inspect --format '{{.Image}}' "$container_name")
    container_config_label=$(sudo docker container inspect \
        --format '{{index .Config.Labels "debian-dots.open-webui-config"}}' "$container_name")
fi

if [ "$container_image_id" = "$image_id" ] && [ "$container_config_label" = "$config_version" ]; then
    echo "Open WebUI is already current at http://localhost:${host_port}"
    exit 0
fi

if [ -n "$container_image_id" ]; then
    # Open WebUI stores these settings in its persistent database, where they
    # take precedence over container environment variables after first start.
    # Update just the document and model settings while preserving all user data.
    sudo docker stop --time 30 "$container_name" >/dev/null
    if ! sudo docker run --rm \
        -v open-webui:/app/backend/data \
        --entrypoint python3 \
        "$image" -c '
import json
import shutil
import sqlite3
import time

database = "/app/backend/data/webui.db"
backup = f"{database}.debian-dots.bak"
connection = sqlite3.connect(database)
try:
    connection.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    shutil.copy2(database, backup)
    metadata = {
        "capabilities": {
            "file_upload": True,
            "file_context": True,
            "builtin_tools": False,
        },
        "builtinTools": {"files": False},
    }
    updates = {
        "rag.bypass_embedding_and_retrieval": True,
        "models.default_metadata": metadata,
        # Keep speech transcription on the bundled local Whisper engine.
        "audio.stt.engine": "",
    }
    for key, value in updates.items():
        connection.execute(
            "INSERT INTO config (key, value, updated_at) VALUES (?, json(?), ?) "
            "ON CONFLICT(key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at",
            (key, json.dumps(value), int(time.time())),
        )

    # Install a reusable slash prompt for English practice. This Open WebUI
    # database requires an owner, so attach it to the first registered user.
    # Keep a collision with a user-created command untouched.
    prompt_id = "6d611a50-0c65-4ec7-8f57-5c5e4fb2bca1"
    prompt_command = "practice_english"
    prompt_content = """Act as my patient English conversation tutor. Speak in English by default and adapt to my level. Keep the exchange natural and ask one question at a time. After each answer, first respond to what I said, then give one concise correction in this format: Natural version: ... / Note: ... . Explain in Spanish only when I ask or seem stuck. Encourage complete sentences, but do not overcorrect small mistakes when the meaning is clear. If I ask to role-play, set up a practical situation such as travel, ordering food, or work. If I say ‘quiz me’, ask one question at a time. If I say ‘free chat’, keep corrections brief."""
    owner = connection.execute(
        "SELECT id FROM \"user\" ORDER BY created_at, id LIMIT 1"
    ).fetchone()
    prompt_exists = connection.execute(
        "SELECT id FROM prompt WHERE id = ?", (prompt_id,)
    ).fetchone()
    command_owner = connection.execute(
        "SELECT id FROM prompt WHERE command = ?", (prompt_command,)
    ).fetchone()
    if owner and (not command_owner or command_owner[0] == prompt_id):
        if not prompt_exists:
            connection.execute(
                "INSERT INTO prompt "
                "(id, command, user_id, name, content, data, meta, tags, is_active, version_id, created_at, updated_at) "
                "VALUES (?, ?, ?, ?, ?, json(?), json(?), json(?), 1, NULL, ?, ?)",
                (
                    prompt_id,
                    prompt_command,
                    owner[0],
                    "English conversation practice",
                    prompt_content,
                    "{}",
                    "{}",
                    json.dumps(["language-learning", "english"]),
                    int(time.time()),
                    int(time.time()),
                ),
            )
        else:
            connection.execute(
                "UPDATE prompt SET name = ?, content = ?, tags = json(?), "
                "is_active = 1, updated_at = ? WHERE id = ?",
                (
                    "English conversation practice",
                    prompt_content,
                    json.dumps(["language-learning", "english"]),
                    int(time.time()),
                    prompt_id,
                ),
            )
        if connection.execute(
            "SELECT 1 FROM sqlite_master WHERE type = ? AND name = ?",
            ("table", "access_grant"),
        ).fetchone():
            connection.execute(
                "INSERT OR IGNORE INTO access_grant "
                "(id, resource_type, resource_id, principal_type, principal_id, permission, created_at) "
                "VALUES (?, ?, ?, ?, ?, ?, ?)",
                (
                    "dd-english-prompt-public",
                    "prompt",
                    prompt_id,
                    "user",
                    "*",
                    "read",
                    int(time.time()),
                ),
            )

    if connection.execute(
        "SELECT 1 FROM sqlite_master WHERE type = ? AND name = ?",
        ("table", "model"),
    ).fetchone():
        rows = connection.execute(
            "SELECT id, meta FROM model WHERE id = ?", ("qwen2.5-coder:3b",)
        ).fetchall()
        for model_id, raw_meta in rows:
            model_meta = json.loads(raw_meta) if raw_meta else {}
            capabilities = model_meta.setdefault("capabilities", {})
            capabilities.update(
                {"file_upload": True, "file_context": True, "builtin_tools": False}
            )
            builtin_tools = model_meta.setdefault("builtinTools", {})
            builtin_tools["files"] = False
            connection.execute(
                "UPDATE model SET meta = json(?) WHERE id = ?",
                (json.dumps(model_meta), model_id),
            )
    connection.commit()
finally:
    connection.close()
'
    then
        sudo docker start "$container_name" >/dev/null
        echo 'Could not update Open WebUI document settings; the existing container was restarted.' >&2
        exit 1
    fi
    sudo docker rm "$container_name" >/dev/null
fi

sudo docker run -d \
    --name "$container_name" \
    --restart unless-stopped \
    --label "$config_label" \
    --add-host=host.docker.internal:host-gateway \
    -p "127.0.0.1:${host_port}:8080" \
    -v open-webui:/app/backend/data \
    -e OLLAMA_BASE_URL=http://host.docker.internal:11434 \
    -e BYPASS_EMBEDDING_AND_RETRIEVAL=true \
    -e 'AUDIO_STT_ENGINE=' \
    -e 'DEFAULT_MODEL_METADATA={"capabilities":{"file_upload":true,"file_context":true,"builtin_tools":false},"builtinTools":{"files":false}}' \
    "$image" >/dev/null

echo "Open WebUI is available at http://localhost:${host_port}. Chat uploads preload extracted text without file tools or embeddings."
