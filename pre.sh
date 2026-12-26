#!/bin/bash
set -euo pipefail

# shellcheck disable=SC1091
source /install.conf

set_locale() {
	sed -i 's/^#en_US\.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
	locale-gen
	echo "LANG=en_US.UTF-8" > /etc/locale.conf
}
set_date() {
	ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
	hwclock --systohc --utc
	date
}
set_hostname() {
	echo "$TARGET_HOST" > /etc/hostname
	grep -qE '^127\.0\.0\.1[[:space:]]+localhost' /etc/hosts || echo "127.0.0.1    localhost" >> /etc/hosts
	grep -qE '^::1[[:space:]]+localhost' /etc/hosts || echo "::1          localhost" >> /etc/hosts
	grep -qE "^127\.0\.1\.1[[:space:]]+$TARGET_HOST" /etc/hosts || echo "127.0.1.1    $TARGET_HOST" >> /etc/hosts
}
setup_user() {
	echo "Enter Password for Root"
	passwd
	useradd -m -g users -G wheel -s /bin/bash "$TARGET_USER"
	chfn "$TARGET_USER"
	echo "Enter Password for user $TARGET_USER"
	passwd "$TARGET_USER"
	EDITOR=nano visudo
}
setup_swap() {
	# 8 GiB swap on ext4 root; on btrfs a swapfile needs a dedicated subvolume instead.
	fallocate -l 8G /swapfile
	chmod 0600 /swapfile
	mkswap -U clear /swapfile
	swapon /swapfile
	grep -qE '^/swapfile[[:space:]]' /etc/fstab || echo -e "/swapfile\tnone\tswap\tpri=10\t0 0" >> /etc/fstab
}
setup_headless() {
	./headless.sh "$TARGET_USER" "$WIFI_SSID" "$WIFI_PASSWORD"
}

set_locale
set_date
set_hostname
setup_user
setup_headless
setup_swap
chmod +x /systemd-boot.sh
/systemd-boot.sh
