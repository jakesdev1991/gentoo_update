#!/bin/bash
# Restore from a backup-everything snapshot. DRY-RUN by default.
# Usage: restore.sh <snapshot-dir> [--apply]
set -u
SNAP="${1:?snapshot dir required}"
APPLY="${2:-}"
run() { if [ "$APPLY" = "--apply" ]; then echo "+ $*"; eval "$*"; else echo "[dry-run] $*"; fi; }
echo "restore source: $SNAP (apply=${APPLY:-no})"
cat "$SNAP/MANIFEST.txt" 2>/dev/null
run "sudo cp -r $SNAP/portage/etc-portage/. /etc/portage/"
run "sudo cp $SNAP/portage/world.txt /var/lib/portage/world"
run "sudo cp $SNAP/system/fstab /etc/fstab"
run "sudo cp -r $SNAP/system/sysctl.d/. /etc/sysctl.d/"
run "mkdir -p ~/.config/systemd/user && cp $SNAP/units-user/*.service ~/.config/systemd/user/"
run "sudo cp $SNAP/units-system/*.service /etc/systemd/system/"
run "rsync -a $SNAP/chrome/google-chrome-canary ~/.config/ 2>/dev/null"
run "rsync -a $SNAP/chrome/google-chrome-unstable ~/.config/ 2>/dev/null"
run "emerge --pretend --update --deep --newuse @world"
echo "NOTE: key VALUES never backed up; re-place from ~/Downloads/keys per inventory/key-files-names-only.txt"
echo "NOTE: models not copied; see inventory/models.txt for sizes/sources"
echo "RESTORE_PLAN_DONE"
