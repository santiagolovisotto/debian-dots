#if [ -z "$WAYLAND_DISPLAY" ] && [ "${XDG_VTNR:-0}" -eq 1 ]; then
#    exec sway
#fi

if [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
