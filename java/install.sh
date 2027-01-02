#!/usr/bin/env bash

set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
gradle_version=8.14.3
gradle_sha256=bd71102213493060956ec229d946beee57158dbd89d0e62b91bca0fa2c5f3531
gradle_dir="$HOME/.local/opt/gradle-$gradle_version"

sudo apt update
sudo apt install -y default-jdk maven ca-certificates curl unzip python3

# Debian 13 proporciona /usr/lib/jvm/default-java con default-jdk.
if [[ ! -x /usr/lib/jvm/default-java/bin/javac ]]; then
    echo "No se encontró el JDK de Debian en /usr/lib/jvm/default-java." >&2
    exit 1
fi

# Gradle de Debian puede ser demasiado antiguo para Java 21.
# Usar una distribución oficial con su SHA-256 publicado.
if [[ ! -x "$gradle_dir/bin/gradle" ]]; then
    if [[ -e "$gradle_dir" ]]; then
        echo "La instalación de Gradle está incompleta en $gradle_dir." >&2
        exit 1
    fi
    temp_dir="$(mktemp -d)"
    trap 'rm -rf "$temp_dir"' EXIT
    archive="gradle-$gradle_version-bin.zip"
    curl -fL --retry 3 "https://services.gradle.org/distributions/$archive" -o "$temp_dir/$archive"
    printf '%s  %s\n' "$gradle_sha256" "$temp_dir/$archive" | sha256sum --check
    unzip -q "$temp_dir/$archive" -d "$temp_dir"
    mkdir -p "$HOME/.local/opt"
    mv "$temp_dir/gradle-$gradle_version" "$gradle_dir"
fi

mkdir -p "$HOME/.local/bin"
ln -sfn "$gradle_dir/bin/gradle" "$HOME/.local/bin/gradle"
install -Dm644 "$script_dir/env.sh" "${XDG_CONFIG_HOME:-$HOME/.config}/java/env.sh"
# Cargar el entorno también para verificar esta instalación.
source "${XDG_CONFIG_HOME:-$HOME/.config}/java/env.sh"
java -version
javac -version
mvn --version
gradle --version
python3 "$script_dir/../vscode/configure-java.py"
