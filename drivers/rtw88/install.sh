#!/usr/bin/env bash

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source_dir="$script_dir"
package_name='rtw88'
package_version=$(awk -F '"' '/^PACKAGE_VERSION=/ {print $2}' "$source_dir/dkms.conf")
dkms_source="/usr/src/${package_name}-${package_version}"
kernel_release=$(uname -r)

if [ -z "$package_version" ]; then
    echo 'Could not read the rtw88 DKMS version.' >&2
    exit 1
fi

sudo apt install -y dkms "linux-headers-${kernel_release}"
if [ ! -e "/lib/modules/${kernel_release}/build" ]; then
    echo "Kernel headers for ${kernel_release} are still missing after apt install." >&2
    exit 1
fi

source_matches=false
if [ -d "$dkms_source" ] && diff -qr "$source_dir" "$dkms_source" >/dev/null; then
    source_matches=true
fi

module_installed=false
if sudo dkms status -m "$package_name" -v "$package_version" -k "$kernel_release" 2>/dev/null \
    | grep -q 'installed'; then
    module_installed=true
fi

if [ "$source_matches" != true ]; then
    if sudo dkms status -m "$package_name" -v "$package_version" >/dev/null 2>&1; then
        sudo dkms remove "${package_name}/${package_version}" --all
    fi
    sudo rm -rf -- "$dkms_source"
    sudo install -d -m 0755 "$dkms_source"
    sudo cp -a "$source_dir"/. "$dkms_source"/
    sudo dkms add "$dkms_source"
    module_installed=false
fi

if [ "$module_installed" != true ]; then
    sudo dkms install "${package_name}/${package_version}" -k "$kernel_release"
fi

if ! sudo cmp -s "$source_dir/rtw88.conf" /etc/modprobe.d/rtw88.conf; then
    sudo install -D -m 0644 "$source_dir/rtw88.conf" /etc/modprobe.d/rtw88.conf
fi
sudo install -d -m 0755 /lib/firmware/rtw88
for firmware in "$source_dir"/firmware/*.bin; do
    firmware_path="/lib/firmware/rtw88/$(basename "$firmware")"
    if ! sudo cmp -s "$firmware" "$firmware_path"; then
        sudo install -m 0644 "$firmware" "$firmware_path"
    fi
done
sudo depmod -a "$kernel_release"

if [ "$module_installed" = true ] && [ "$source_matches" = true ]; then
    echo 'rtw88 is current for this kernel; firmware and configuration are synchronized.'
else
    echo 'rtw88 is installed with DKMS. Reboot to load the driver and apply its modprobe configuration.'
fi
