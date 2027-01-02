if [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/java/env.sh" ]; then
    . "${XDG_CONFIG_HOME:-$HOME/.config}/java/env.sh"
fi

#if [ -z "$WAYLAND_DISPLAY" ] && [ "${XDG_VTNR:-0}" -eq 1 ]; then
#    exec sway
#fi

if [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
