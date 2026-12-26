#!/bin/bash

# Edit these to taste; headless.sh picks up the username and hostname automatically.
TARGET_USER="rahul"
TARGET_HOST="msi-b10mw"
WIFI_SSID="JioFi4_19C854"
WIFI_PASSWORD=""   # leave empty for an open (unencrypted) network

set_locale() {
	sed -i 's/#en_US.UTF-8/en_US.UTF-8/g' /etc/locale.gen
	locale-gen
	echo "LANG=en_US.UTF-8" >> /etc/locale.conf
}
set_date() {
	ln -sf /usr/share/zoneinfo/Asia/Kolkata /etc/localtime
	hwclock --systohc --utc
	date
}
set_hostname() {
	echo "$TARGET_HOST" > /etc/hostname
	echo "127.0.0.1    localhost" >> /etc/hosts
	echo "::1          localhost" >> /etc/hosts
	echo "127.0.1.1    $TARGET_HOST" >> /etc/hosts
}
enable_networkmanager() {
	systemctl enable NetworkManager
}
setup_user() {
	echo "Enter Passeord for Root"
	passwd
	useradd -m -g users -G wheel -s /bin/bash "$TARGET_USER"
	chfn "$TARGET_USER"
	echo "Enter Password for user $TARGET_USER"
	passwd "$TARGET_USER"
	EDITOR=nano visudo
}
setup_swap() {
	dd if=/dev/zero of=/swapfile bs=1M count=8192 status=progress
	chmod 0600 /swapfile
	mkswap -U clear /swapfile
	swapon /swapfile
	echo -e "/swapfile\tnone\tswap\tpri=10\t0 0" >> /etc/fstab
}
setup_headless() {
	./headless.sh "$TARGET_USER" "$WIFI_SSID" "$WIFI_PASSWORD"
}

set_locale
set_date
set_hostname
enable_networkmanager
setup_user
setup_headless
setup_swap
chmod 777 systemd-boot.sh
./systemd-boot.sh
