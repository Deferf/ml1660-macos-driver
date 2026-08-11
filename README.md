# Samsung ML-1660 driver for macOS (Apple Silicon)

A working CUPS driver for the Samsung ML-1660 laser printer over USB
(`0x04E8:0x3301`) on macOS 26 / arm64, where Apple ships no driver and the
printer has no AirPrint support.

Built and verified on macOS 26.5, CUPS 2.3.4, Apple Silicon. Prints.

## Why this is needed

The ML-1660 is a *host-based* printer: it contains no PostScript or PCL
interpreter. The computer has to rasterize each page and send compressed
scanlines in Samsung's proprietary **QPDL / SPL2** format — this model speaks
QPDL version 3, band size 128, compression algorithm `0x11`, at 600 or
1200x600 dpi. That conversion is the entire job of the driver.

Samsung's own driver is x86 Windows GDI code; it can neither run nor be ported
on arm64 macOS. What survives is the *protocol*, which was reverse-engineered
from those drivers years ago and reimplemented as the GPL project
[SpliX](https://github.com/OpenPrinting/splix). This repository is that
implementation, compiled natively for Apple Silicon and fixed to build and
install on a modern, sealed-system-volume macOS.

## Install

```sh
sudo ./install.sh                # creates a queue named ML1660
sudo QUEUE=Laser ./install.sh    # ...or name it yourself
```

Then print from any app, or:

```sh
lp -d ML1660 file.pdf
lp -d ML1660 -o Resolution=1200x600dpi -o TonerDensity=Dark file.pdf
```

Resulting pipeline: `PDF → cgpdftoraster → rastertoqpdl → usb backend`.

Remove everything with `sudo ./uninstall.sh`.

## Contents

| File             | Purpose                                                       |
| ---------------- | ------------------------------------------------------------- |
| `rastertoqpdl`   | CUPS filter: CUPS raster → QPDL v3. arm64 Mach-O               |
| `ml1660.ppd`     | PPD for the ML-1660 (resolutions, trays, duplex, toner)        |
| `install.sh`     | Installs filter + PPD, discovers the USB device, makes a queue |
| `uninstall.sh`   | Removes all three                                              |
| `build.sh`       | Rebuilds the filter from pinned upstream source                |
| `module.mk.patch`| The two build fixes described below                            |

## Building from source

```sh
./build.sh
```

This clones SpliX at pinned commit `4854286`, applies `module.mk.patch`, and
builds with `make DISABLE_JBIG=1 THREADS=4`. Two fixes are needed on macOS:

1. Upstream's build invokes `pkg-config`, which macOS does not ship — switched
   to the `cups-config` that comes with the OS.
2. Removed hardcoded MacPorts `/opt/local` include and library paths, which
   otherwise poison the compile and link lines.

JBIG is disabled because it is only used by the color CLP models; it also
carries patent baggage upstream warns about. The ML-1660's grayscale path uses
algorithm `0x11`, which is always compiled in.

## macOS-specific notes

- Upstream's `make install` targets `/usr/share/cups/model`, which lives on the
  **sealed, read-only system volume** on modern macOS and cannot be written even
  as root. The PPD goes to `/Library/Printers/PPDs/Contents/Resources` instead.
- `/usr/libexec/cups/filter` appears to be on the system volume but is firmlinked
  to the data volume, so the filter installs there normally.
- `lpadmin` will warn that *"printer drivers are deprecated and will stop working
  in a future version of CUPS."* That is upstream CUPS 3.x removing PPD/filter
  drivers, not a fault in this install. When macOS ships CUPS 3, the fix will be
  to wrap this same filter in a printer application — the QPDL conversion itself
  remains valid.

## License and attribution

**GPL-2.0-only**, inherited from SpliX — see [`COPYING`](COPYING).

`rastertoqpdl` and `ml1660.ppd` are the work of Aurélien Croc (AP²C) and the
SpliX contributors listed in [`AUTHORS.splix`](AUTHORS.splix); upstream lives at
<https://github.com/OpenPrinting/splix>. This repository is a derived work: it
adds macOS build fixes (`module.mk.patch`), packaging, and installer scripts, and
distributes a compiled arm64 binary whose corresponding source is obtainable via
`build.sh` at the pinned commit above.

No Samsung code was decompiled or redistributed. Nothing here is affiliated with
or endorsed by Samsung or HP.
