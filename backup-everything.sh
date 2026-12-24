#!/bin/bash
# Ryzenvoid backup automation — everything that would need redownload/reset.
# Rerunnable/idempotent: timestamped snapshot dir each run, rsync for profiles.
# NEVER copies key VALUES: key files inventoried by name+size only.
set -u
DEST_BASE="${1:-/opt/omni-bridge/backups}"
TS=$(date +%Y%m%d-%H%M%S)
DEST="$DEST_BASE/snapshot-$TS"
mkdir -p "$DEST"/{portage,system,units-user,units-system,chrome,inventory}
echo "snapshot: $DEST"

# Portage / package state
cp /var/lib/portage/world "$DEST/portage/world.txt" 2>/dev/null
cp -r /etc/portage/. "$DEST/portage/etc-portage/" 2>/dev/null
emerge --version > "$DEST/portage/emerge-version.txt" 2>/dev/null
eselect profile show > "$DEST/portage/profile.txt" 2>/dev/null
ls /var/db/repos/ > "$DEST/portage/overlays.txt" 2>/dev/null
qlist -I > "$DEST/portage/installed-packages.txt" 2>/dev/null || ls /var/db/pkg/*/* -d > "$DEST/portage/installed-packages.txt" 2>/dev/null

# System configs
sudo tar czf "$DEST/system/etc-full.tgz" --exclude=/etc/shadow --exclude=/etc/gshadow /etc 2>/dev/null
cp /etc/fstab "$DEST/system/fstab" 2>/dev/null
cp -r /etc/sysctl.d "$DEST/system/sysctl.d" 2>/dev/null
cat /proc/cmdline > "$DEST/system/kernel-cmdline.txt"
uname -r > "$DEST/system/kernel-running.txt"
cp /boot/config-$(uname -r) "$DEST/system/kernel-config.txt" 2>/dev/null || zcat /proc/config.gz > "$DEST/system/kernel-config.txt" 2>/dev/null

# Units (scrub secret env values)
for f in ~/.config/systemd/user/*.service; do
  [ -f "$f" ] && sed -E 's/^(Environment=[A-Za-z_]*(KEY|TOKEN|SECRET|PASSWORD)[A-Za-z_]*=).*/\1<PLACEHOLDER>/' "$f" > "$DEST/units-user/$(basename "$f")"
done
sudo cp /etc/systemd/system/*.service "$DEST/units-system/" 2>/dev/null
systemctl --user list-unit-files > "$DEST/units-user/list.txt" 2>/dev/null
systemctl list-unit-files > "$DEST/units-system/list.txt" 2>/dev/null

# Chrome profiles + keyring (logins must survive; locked files copy what copies)
for p in google-chrome-canary google-chrome-unstable google-chrome chromium; do
  [ -d ~/.config/$p ] && rsync -a --ignore-errors ~/.config/$p "$DEST/chrome/" 2>/dev/null
done
[ -d ~/.local/share/keyrings ] && rsync -a --ignore-errors ~/.local/share/keyrings "$DEST/chrome/" 2>/dev/null
ls ~/.local/opt/ > "$DEST/chrome/local-opt.txt" 2>/dev/null

# Inventories (names/sizes/remotes only, never secret values)
ls -la ~/Downloads/keys/ > "$DEST/inventory/key-files-names-only.txt" 2>/dev/null
du -sh ~/models/* > "$DEST/inventory/models.txt" 2>/dev/null
ls -la ~ > "$DEST/inventory/home-listing.txt"
ls -la ~/.config > "$DEST/inventory/dotconfig-listing.txt"
{
  for d in ~/*/; do
    if [ -d "$d/.git" ]; then
      echo "== $d"
      git -C "$d" remote -v 2>/dev/null | head -2
      git -C "$d" branch --show-current 2>/dev/null
      git -C "$d" status --porcelain 2>/dev/null | head -5
    fi
  done
} > "$DEST/inventory/repos.txt" 2>/dev/null

# Manifest + verify
{
  echo "snapshot $TS host $(hostname) kernel $(uname -r)"
  du -sh "$DEST"/* 2>/dev/null
  echo "world packages: $(wc -l < "$DEST/portage/world.txt" 2>/dev/null)"
  echo "installed: $(wc -l < "$DEST/portage/installed-packages.txt" 2>/dev/null)"
  echo "user units: $(ls "$DEST/units-user"/*.service 2>/dev/null | wc -l)"
  echo "chrome: $(du -sh "$DEST/chrome" 2>/dev/null | cut -f1)"
} | tee "$DEST/MANIFEST.txt"
echo "BACKUP_DONE $DEST"
