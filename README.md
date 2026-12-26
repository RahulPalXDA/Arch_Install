# Arch install scripts

Boot an Arch Linux live USB in **UEFI mode**, create the partitions below, then run `base.sh` from this directory.

## Expected partition layout (`/dev/nvme0n1`)

| Partition | Type | Mount | Notes |
|---|---|---|---|
| `p1` | FAT32 (`boot, esp`) | `/boot` | EFI System Partition |
| `p2` | ext4 | `/` | root |
| `p3` | ext4 | `/home` | home |

Formatting paths are hardcoded in `base.sh`; create the partitions first with `gdisk`/`cfdisk` and double-check `lsblk` on the target machine.

## Configuration

Edit `install.conf` once — all scripts source it:

- `TIMEZONE` — used by `pre.sh`
- `KERNEL` — installed by `base.sh` and used in systemd-boot entries (e.g. `linux-lts`, `linux`)
- `TARGET_USER`, `TARGET_HOST` — user/hostname for `pre.sh` and SSH/mDNS in `headless.sh`
- `WIFI_SSID`, `WIFI_PASSWORD` — NetworkManager profile (empty password = open network)

Swap size is hardcoded to 8 GiB in `pre.sh`.

## Run order

```bash
./base.sh                 # formats, mounts, pacstrap, genfstab, copies scripts to /mnt, enters chroot
# inside chroot:
./pre.sh                  # locale, time, hostname, user + passwords, visudo, Wi-Fi/SSH, 8 GiB swap, systemd-boot
exit                      # leave chroot
./finish.sh               # unmount /mnt and sync (run on the installer USB)
reboot                    # remove the installer USB
```

## After reboot

The installed system auto-connects to `$WIFI_SSID` through **NetworkManager** (`autoconnect=true`, DHCP on IPv4/IPv6, no interface locked) and publishes `$TARGET_HOST.local` via Avahi:

```bash
ssh <TARGET_USER>@<TARGET_HOST>.local     # password set in pre.sh
```

If `.local` doesn't resolve from your client, use the IP from your router's DHCP leases. The Wi-Fi connection is a normal NetworkManager profile, so it stays fully editable/removable:

```bash
nmcli con delete '<WIFI_SSID>'
nmcli con edit '<WIFI_SSID>'
nmtui
```

Root SSH login is disabled; `<TARGET_USER>` is in `wheel` with sudo access.
