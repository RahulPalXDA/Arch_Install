#!/bin/bash
# Runs inside arch-chroot after pre.sh has set the hostname, user and password.
# Configures a normal NetworkManager Wi-Fi profile (easy to edit/delete later),
# enables SSH for the created user, and publishes the hostname via mDNS.
set -euo pipefail

if [[ $# -eq 0 && -f /install.conf ]]; then
	# shellcheck disable=SC1091
	source /install.conf
	set -- "$TARGET_USER" "$WIFI_SSID" "$WIFI_PASSWORD"
fi

TARGET_USER="${1:?usage: headless.sh <username> <wifi-ssid> [wifi-password]}"
WIFI_SSID="${2:?usage: headless.sh <username> <wifi-ssid> [wifi-password]}"
WIFI_PASSWORD="${3:-}"
HOSTNAME="$(</etc/hostname)"

# NetworkManager keyfile values are plain text; keep SSID/password portable.
SSID_RE='^[A-Za-z0-9_. -]+$'
if [[ ! "$WIFI_SSID" =~ $SSID_RE ]]; then
	echo "ERROR: WIFI_SSID may only contain letters, digits, space, '_', '-', '.'" >&2
	exit 1
fi
if [[ "$WIFI_PASSWORD" == *$'\n'* ]]; then
	echo "ERROR: WIFI_PASSWORD must not contain a newline." >&2
	exit 1
fi
PS_KEYFILE="${WIFI_PASSWORD//\\/\\\\}"
id "$TARGET_USER" >/dev/null 2>&1 || { echo "ERROR: user '$TARGET_USER' does not exist." >&2; exit 1; }

# --- 1. NetworkManager connection profile -----------------------------------
# A standard keyfile under /etc/NetworkManager/system-connections: NetworkManager
# owns it completely. Delete later with: nmcli con delete "$WIFI_SSID"
CONN_DIR=/etc/NetworkManager/system-connections
CONN_FILE="$CONN_DIR/$WIFI_SSID.nmconnection"
install -d -m 0700 -o root -g root "$CONN_DIR"

if [[ -f "$CONN_FILE" ]]; then
	echo "Keeping existing NetworkManager profile: $CONN_FILE"
else
	CONN_UUID="$(cat /proc/sys/kernel/random/uuid)"
	{
		printf '[connection]\n'
		printf 'id=%s\n' "$WIFI_SSID"
		printf 'uuid=%s\n' "$CONN_UUID"
		printf 'type=wifi\n'
		printf 'autoconnect=true\n'
		printf '\n[wifi]\n'
		printf 'mode=infrastructure\n'
		printf 'ssid=%s\n' "$WIFI_SSID"
		if [[ -n "$PS_KEYFILE" ]]; then
			printf '\n[wifi-security]\n'
			printf 'key-mgmt=wpa-psk\n'
			printf 'psk=%s\n' "$PS_KEYFILE"
		fi
		printf '\n[ipv4]\n'
		printf 'method=auto\n'
		printf '\n[ipv6]\n'
		printf 'method=auto\n'
	} > "$CONN_FILE"
	chown root:root "$CONN_FILE"
	chmod 0600 "$CONN_FILE"
fi
systemctl enable NetworkManager.service

# --- 2. SSH for the user created in pre.sh (password auth, no root login) ----
install -d -m 0755 -o root -g root /etc/ssh/sshd_config.d
if [[ -f /etc/ssh/sshd_config.d/99-headless.conf ]]; then
	echo "Keeping existing SSH config: /etc/ssh/sshd_config.d/99-headless.conf"
else
	cat > /etc/ssh/sshd_config.d/99-headless.conf <<'EOF'
# Allow the admin user to log in with the password set during pre.sh.
PermitRootLogin no
PasswordAuthentication yes
PubkeyAuthentication yes
EOF
fi
systemctl enable sshd.service sshdgenkeys.service

if [[ "$(passwd -S "$TARGET_USER" | awk '{print $2}')" != "P" ]]; then
	echo "WARNING: '$TARGET_USER' has no active password yet; set one with: passwd $TARGET_USER" >&2
fi

# --- 3. mDNS so <hostname>.local resolves on the LAN ------------------------
# Avahi advertises <HOSTNAME>.local; short <HOSTNAME> needs '.local' in the
# client's DNS search domain (or an /etc/hosts entry on the client).
systemctl enable avahi-daemon.service

echo
echo "Headless setup ready:"
echo "  Wi-Fi profile : $WIFI_SSID (NetworkManager, autoconnect=yes, no interface locked)"
echo "  Remove Wi-Fi  : nmcli con delete '$WIFI_SSID'"
echo "  SSH           : ssh $TARGET_USER@$HOSTNAME.local   (password from pre.sh)"
echo "  Root SSH      : disabled"
echo
