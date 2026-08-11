#!/bin/bash
# Install the Samsung ML-1660 (QPDL) driver into CUPS on macOS.
#   usage: sudo ./install.sh   [QUEUE=name]
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "This installer must run as root:  sudo $0" >&2
    exit 1
fi

SRC="$(cd "$(dirname "$0")" && pwd)"
QUEUE="${QUEUE:-ML1660}"
FILTERDIR="$(cups-config --serverbin)/filter"
PPDREPO="/Library/Printers/PPDs/Contents/Resources"

# 1. The QPDL raster filter. ServerBin is firmlinked to the data volume,
#    so this works without touching the sealed system volume.
install -o root -g wheel -m 0755 "$SRC/rastertoqpdl" "$FILTERDIR/rastertoqpdl"
xattr -c "$FILTERDIR/rastertoqpdl" 2>/dev/null || true
echo "installed filter: $FILTERDIR/rastertoqpdl"

# 2. The PPD, so the model also shows up in System Settings > Printers.
install -d -o root -g admin -m 0755 "$PPDREPO"
install -o root -g admin -m 0644 "$SRC/ml1660.ppd" "$PPDREPO/Samsung ML-1660.ppd"
echo "installed PPD:    $PPDREPO/Samsung ML-1660.ppd"

# 3. Find the printer on USB (serial number differs per unit, so discover it).
URI="$(lpinfo -v 2>/dev/null | awk '/usb:.*ML-1660/ {print $2; exit}')"
if [ -z "$URI" ]; then
    echo "No ML-1660 found on USB. Make sure it is plugged in and powered on." >&2
    exit 1
fi

# 4. Create/refresh the print queue.
lpadmin -p "$QUEUE" -E -v "$URI" -P "$SRC/ml1660.ppd" \
        -D "Samsung ML-1660 (QPDL)" -L "USB" -o printer-is-shared=false
cupsaccept "$QUEUE"
cupsenable "$QUEUE"

echo
echo "queue '$QUEUE' -> $URI"
lpstat -p "$QUEUE"
echo
echo "Test it with:  lp -d $QUEUE /path/to/file.pdf"
