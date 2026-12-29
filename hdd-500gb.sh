#!/usr/bin/env bash
set -Eeuo pipefail

# Configure the HDD-500GB ext4 disk and run Jellyfin in Docker.
# Run with: sudo ./hdd-500gb.sh

readonly DISK_UUID="b872cca1-e66a-46c0-83ac-c47dd86caa7e"
readonly MOUNT_POINT="/mnt/HDD-500GB"
readonly FSTAB="/etc/fstab"

if [[ ${EUID} -ne 0 ]]; then
    echo "Run this script with sudo: sudo $0" >&2
    exit 1
fi

if [[ -z "${SUDO_USER:-}" || "${SUDO_USER}" == "root" ]]; then
    echo "Run this script from your user account with sudo, not from a root shell." >&2
    exit 1
fi

if ! getent passwd "$SUDO_USER" >/dev/null; then
    echo "Could not find the invoking user: $SUDO_USER" >&2
    exit 1
fi

USER_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
JELLY_DIR="$USER_HOME/jellyfin"
DISK_PATH="/dev/disk/by-uuid/$DISK_UUID"

if [[ ! -b "$DISK_PATH" ]]; then
    echo "Disk UUID $DISK_UUID was not found. Refusing to change fstab." >&2
    echo "Available disks:" >&2
    lsblk -f >&2
    exit 1
fi

FS_TYPE="$(/usr/sbin/blkid -s TYPE -o value "$DISK_PATH")"
if [[ "$FS_TYPE" != "ext4" ]]; then
    echo "Expected ext4 on $DISK_PATH, found '${FS_TYPE:-unknown}'. Refusing to mount." >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "Docker is not installed. Install it first, then run this script again." >&2
    exit 1
fi
if ! docker compose version >/dev/null 2>&1; then
    echo "Docker Compose plugin is not available. Install it first, then retry." >&2
    exit 1
fi

install -d -m 0755 "$MOUNT_POINT"

# Never silently replace an existing mount from another disk.
if mountpoint -q "$MOUNT_POINT"; then
    MOUNTED_UUID="$(findmnt -n -o UUID --target "$MOUNT_POINT" || true)"
    if [[ "$MOUNTED_UUID" != "$DISK_UUID" ]]; then
        echo "$MOUNT_POINT is already mounted from UUID ${MOUNTED_UUID:-unknown}; refusing to continue." >&2
        exit 1
    fi
fi

# Keep exactly one entry for this disk/mount point and preserve a dated backup.
if [[ ! -f "$FSTAB" ]]; then
    echo "Could not read $FSTAB; refusing to continue." >&2
    exit 1
fi
cp -a "$FSTAB" "$FSTAB.bak.$(date +%Y%m%d-%H%M%S)"
awk -v uuid="UUID=$DISK_UUID" -v mount="$MOUNT_POINT" '
    /^[[:space:]]*#/ { print; next }
    $1 == uuid || $2 == mount { next }
    { print }
' "$FSTAB" > "$FSTAB.tmp"
printf 'UUID=%s %s ext4 defaults,nofail 0 2\n' "$DISK_UUID" "$MOUNT_POINT" >> "$FSTAB.tmp"
cat "$FSTAB.tmp" > "$FSTAB"
rm -f "$FSTAB.tmp"

systemctl daemon-reload

if mountpoint -q "$MOUNT_POINT"; then
    : # The mounted filesystem was checked above.
else
    mount "$MOUNT_POINT"
fi

if ! systemctl is-active --quiet docker; then
    systemctl enable --now docker
fi

install -d -o "$SUDO_USER" -g "$(id -gn "$SUDO_USER")" -m 0755 \
    "$JELLY_DIR" "$JELLY_DIR/config" "$JELLY_DIR/cache"

cat > "$JELLY_DIR/compose.yaml" <<'COMPOSE'
services:
  jellyfin:
    image: jellyfin/jellyfin:latest
    container_name: jellyfin
    network_mode: host
    environment:
      TZ: America/Argentina/Buenos_Aires
    volumes:
      - ./config:/config
      - ./cache:/cache
      - /mnt/HDD-500GB:/media:ro
    restart: unless-stopped
COMPOSE
chown "$SUDO_USER:$(id -gn "$SUDO_USER")" "$JELLY_DIR/compose.yaml"

cd "$JELLY_DIR"
docker compose up -d

echo
echo "HDD-500GB mounted at $MOUNT_POINT"
echo "Jellyfin data is in $JELLY_DIR"
echo "Open Jellyfin at http://localhost:8096"
findmnt "$MOUNT_POINT"
docker compose ps
