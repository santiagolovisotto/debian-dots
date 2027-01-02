#!/usr/bin/env python3
"""Actualiza solo las opciones Java en settings.json, conservando JSONC."""
import json
import os
from pathlib import Path
import re
import shutil

KEYS = ("java.configuration.runtimes", "java.import.gradle.java.home")
TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*[\s\S]*?\*/')
TRAILING = re.compile(r'"(?:\\.|[^"\\])*"|,(?=\s*[}\]])')


def clean_jsonc(text):
    def remove_comment(match):
        token = match.group()
        if token.startswith('"'):
            return token
        return re.sub(r"[^\n]", " ", token)

    text = TOKEN.sub(remove_comment, text)
    return TRAILING.sub(lambda m: " " if m.group() == "," else m.group(), text)


def properties(text):
    """Devuelve los valores y sus posiciones en el texto original."""
    clean = clean_jsonc(text)
    decoder = json.JSONDecoder()
    obj = json.loads(clean)
    if not isinstance(obj, dict):
        raise ValueError("settings.json debe contener un objeto")
    pos = clean.index("{") + 1
    spans = {}
    while True:
        while clean[pos].isspace():
            pos += 1
        if clean[pos] == "}":
            break
        key, pos = decoder.raw_decode(clean, pos)
        while clean[pos].isspace():
            pos += 1
        if clean[pos] != ":":
            raise ValueError("Falta ':' en settings.json")
        pos += 1
        while clean[pos].isspace():
            pos += 1
        start = pos
        _, pos = decoder.raw_decode(clean, pos)
        spans[key] = (start, pos)
        while clean[pos].isspace():
            pos += 1
        if clean[pos] == ",":
            pos += 1
        elif clean[pos] != "}":
            raise ValueError("Separador inválido en settings.json")
    return obj, spans


def main():
    template = Path(__file__).with_name("settings.json").read_text(encoding="utf-8")
    defaults, _ = properties(template)
    config = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
    target = config / "Code/User/settings.json"
    original = target.read_text(encoding="utf-8") if target.exists() else "{}\n"
    current, spans = properties(original)
    updated = original
    replacements = []
    missing = []
    for key in KEYS:
        value = json.dumps(defaults[key], ensure_ascii=False, indent=4)
        if key in spans:
            if current[key] != defaults[key]:
                replacements.append((*spans[key], value))
        else:
            missing.append(f"    {json.dumps(key)}: {value}")
    for start, end, value in sorted(replacements, reverse=True):
        updated = updated[:start] + value + updated[end:]
    if missing:
        opening = clean_jsonc(updated).index("{") + 1
        addition = "\n" + ",\n".join(missing) + ("," if current else "") + "\n"
        updated = updated[:opening] + addition + updated[opening:]
    properties(updated)
    if updated != original or not target.exists():
        target.parent.mkdir(parents=True, exist_ok=True)
        backup = target.with_name("settings.json.debian-dots.bak")
        if target.exists() and not backup.exists():
            shutil.copy2(target, backup)
        target.write_text(updated, encoding="utf-8")
    print(f"Configuración Java de VS Code lista en {target}.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, IndexError) as error:
        raise SystemExit(f"No se pudo configurar VS Code: {error}")
