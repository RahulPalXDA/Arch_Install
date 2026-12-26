#!/bin/bash
# Run on the installer USB after exiting arch-chroot.
set -euo pipefail

if findmnt /mnt >/dev/null 2>&1; then
	umount -R /mnt
fi
sync
echo "Unmounted /mnt. Remove the installer USB and reboot into the installed system."
