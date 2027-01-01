#!/usr/bin/env python3
"""Instala las preferencias del repo en el perfil predeterminado de Firefox."""
import configparser
import os
from pathlib import Path
import shutil


def read_ini(path):
    config = configparser.ConfigParser(interpolation=None)
    config.read(path, encoding="utf-8")
    return config


def profile_path(root):
    profiles = read_ini(root / "profiles.ini")
    installs = read_ini(root / "installs.ini")
    candidates = []
    for section in installs.sections():
        value = installs.get(section, "Default", fallback="")
        if value:
            path = root / value
            if path.is_dir() and path not in candidates:
                candidates.append(path)
    if len(candidates) == 1:
        return candidates[0]
    for section in profiles.sections():
        if not section.startswith("Profile"):
            continue
        value = profiles.get(section, "Path", fallback="")
        if not value:
            continue
        path = root / value
        if path.is_dir() and profiles.get(section, "Name", fallback="") == "default-esr":
            return path
    for section in profiles.sections():
        if section.startswith("Profile") and profiles.get(section, "Default", fallback="") == "1":
            value = profiles.get(section, "Path", fallback="")
            if value and (root / value).is_dir():
                return root / value
    if len(candidates) > 1:
        raise RuntimeError("Hay varios perfiles predeterminados. Elegí uno en about:profiles.")
    if (root / "profiles.ini").exists():
        raise RuntimeError("No se encontró un perfil válido. Revisá about:profiles.")
    # Primera instalación, antes del primer inicio de Firefox.
    profile = root / "Profiles" / "debian-dots"
    profile.mkdir(parents=True, exist_ok=True)
    (root / "profiles.ini").write_text(
        "[General]\nStartWithLastProfile=1\nVersion=2\n\n"
        "[Profile0]\nName=default-esr\nIsRelative=1\n"
        "Path=Profiles/debian-dots\nDefault=1\n",
        encoding="utf-8",
    )
    return profile


def main():
    home = Path.home()
    xdg = Path(os.environ.get("XDG_CONFIG_HOME", home / ".config")) / "mozilla/firefox"
    legacy = home / ".mozilla/firefox"
    root = next((p for p in (xdg, legacy) if (p / "profiles.ini").exists()), xdg)
    root.mkdir(parents=True, exist_ok=True)
    profile = profile_path(root)
    target = profile / "user.js"
    start = "// BEGIN debian-dots Firefox"
    end = "// END debian-dots Firefox"
    original = target.read_text(encoding="utf-8") if target.exists() else ""
    if start in original or end in original:
        if original.count(start) != 1 or original.count(end) != 1 or original.index(end) < original.index(start):
            raise RuntimeError("El bloque de debian-dots en user.js está incompleto.")
        before, rest = original.split(start, 1)
        _, after = rest.split(end, 1)
        original = before.rstrip() + "\n" + after.lstrip("\n")
    settings = Path(__file__).with_name("user.js").read_text(encoding="utf-8").strip()
    updated = (original.rstrip() + "\n\n" if original.strip() else "") + f"{start}\n{settings}\n{end}\n"
    current = target.read_text(encoding="utf-8") if target.exists() else ""
    if current != updated:
        if target.exists():
            backup = target.with_name("user.js.debian-dots.bak")
            if not backup.exists():
                shutil.copy2(target, backup)
        target.write_text(updated, encoding="utf-8")
    print(f"Firefox configurado en {profile}. Reiniciá Firefox para aplicar los cambios.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, configparser.Error, RuntimeError) as error:
        raise SystemExit(f"No se pudo configurar Firefox: {error}")
