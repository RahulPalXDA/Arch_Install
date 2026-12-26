#!/bin/bash
set -euo pipefail

# shellcheck disable=SC1091
source /install.conf

[[ -d /sys/firmware/efi ]] || { echo "ERROR: not booted in UEFI mode; bootctl requires UEFI." >&2; exit 1; }

root_uuid="$(findmnt -no UUID /)"
[[ -n "$root_uuid" ]] || { echo "ERROR: could not determine root filesystem UUID." >&2; exit 1; }

if grep -qm1 GenuineIntel /proc/cpuinfo; then
	ucode="intel-ucode.img"
else
	ucode="amd-ucode.img"
fi

bootctl install
printf 'editor no\n' > /boot/loader/loader.conf

cat > /boot/loader/entries/arch.conf <<EOF
title	Arch Linux
linux	/vmlinuz-$KERNEL
initrd	/$ucode
initrd	/initramfs-$KERNEL.img
options	root=UUID=$root_uuid rw
EOF

cat > /boot/loader/entries/arch-fallback.conf <<EOF
title	Arch Linux fallback
linux	/vmlinuz-$KERNEL
initrd	/$ucode
initrd	/initramfs-$KERNEL-fallback.img
options	root=UUID=$root_uuid rw
EOF
