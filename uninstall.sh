#!/bin/bash
# Remove the Samsung ML-1660 (QPDL) driver and its queue.
#   usage: sudo ./uninstall.sh   [QUEUE=name]
set -uo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "This uninstaller must run as root:  sudo $0" >&2
    exit 1
fi

QUEUE="${QUEUE:-ML1660}"
FILTERDIR="$(cups-config --serverbin)/filter"
PPDREPO="/Library/Printers/PPDs/Contents/Resources"

lpadmin -x "$QUEUE" 2>/dev/null && echo "removed queue: $QUEUE"
rm -f "$FILTERDIR/rastertoqpdl"      && echo "removed filter: $FILTERDIR/rastertoqpdl"
rm -f "$PPDREPO/Samsung ML-1660.ppd" && echo "removed PPD:    $PPDREPO/Samsung ML-1660.ppd"
echo "Done. Nothing on the sealed system volume was modified."
