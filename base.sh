#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/install.conf"

# Expected partition layout on /dev/nvme0n1 (create with gdisk/cfdisk first):
#   p1: EFI System Partition (flags: boot, esp) -> /boot
#   p2: root  (ext4)                            -> /
#   p3: home  (ext4)                            -> /home
format() {
	mkfs.fat -F32 -n ESP /dev/nvme0n1p1
	mkfs.ext4 -L root /dev/nvme0n1p2
	mkfs.ext4 -L home /dev/nvme0n1p3
}
mount_parts() {
	mount /dev/nvme0n1p2 /mnt
	mkdir -p /mnt/home /mnt/boot
	mount /dev/nvme0n1p3 /mnt/home
	mount /dev/nvme0n1p1 /mnt/boot
}
base_install() {
	pacstrap -c /mnt base base-devel "$KERNEL" linux-firmware intel-ucode amd-ucode sudo nano git ntfs-3g ttf-dejavu ttf-indic-otf noto-fonts-emoji xdg-user-dirs networkmanager openssh avahi
}
gen_fstab () {
	genfstab -U -p /mnt > /mnt/etc/fstab
}
format
mount_parts
base_install
gen_fstab
cp "$SCRIPT_DIR/install.conf" /mnt/install.conf
cp "$SCRIPT_DIR/pre.sh" /mnt/pre.sh
cp "$SCRIPT_DIR/systemd-boot.sh" /mnt/systemd-boot.sh
cp "$SCRIPT_DIR/headless.sh" /mnt/headless.sh
arch-chroot /mnt /bin/bash
