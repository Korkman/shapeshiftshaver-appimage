# ShapeShiftShaver AppImages

[![Release](https://github.com/Korkman/shapeshiftshaver-appimage/actions/workflows/release.yml/badge.svg)](https://github.com/Korkman/shapeshiftshaver-appimage/actions/workflows/release.yml)

[ShapeShiftShaver](https://github.com/alollini/ShapeShiftShaver) by alollini runs Mac OS 9.0.4 on an emulated PowerPC G4. It is based on SheepShaver, and comes with a version of Basilisk II for older Macs. This project packs both as AppImages: one file per program that runs on most Linux desktops, with nothing to install.

The author calls the current versions test releases. **Work on copies of your disk images.** For the original emulators, see [macemu-appimage-builder](https://github.com/Korkman/macemu-appimage-builder).

| Download | Emulates | Needs |
|---|---|---|
| ShapeShiftShaver | PowerPC Mac with Mac OS 9.0.4 | the file "Mac OS ROM" version 1.6 and a disk image with Mac OS 9.0.4 |
| BasiliskII-SSS | 68k Mac with System 7 to Mac OS 8.1 | the ROM file of a 68k Mac and a disk image with Mac OS |

ROM files and Mac OS are not included.

## What you need
A 64-bit PC (x86_64) or 64-bit ARM computer (aarch64) running Linux with glibc 2.35 or newer. That includes Ubuntu 22.04, Debian 12 and Fedora 36, and everything newer. The only other requirement is the library `libharfbuzz`, which comes with practically every desktop. The ARM version has not been tested on a real ARM computer yet. Reports are welcome.

## Usage
Download the file for your computer, for example `ShapeShiftShaver-x86_64.AppImage`, from one of these:
- [Latest release](https://github.com/Korkman/shapeshiftshaver-appimage/releases/latest): the same version as the author's newest release.
- [Continuous release](https://github.com/Korkman/shapeshiftshaver-appimage/releases/tag/continuous): the newest development version, updated daily if something changed.

Then:
```
chmod +x ShapeShiftShaver-x86_64.AppImage
./ShapeShiftShaver-x86_64.AppImage
```
At the first start, a window asks for the ROM file and the disk image. Later, Ctrl and the comma key open it while Mac OS runs. The [author's README](https://github.com/alollini/ShapeShiftShaver#readme) explains the settings and what to change in Mac OS. Its commands work here too, with the AppImage in the place of the program.

### Installing (optional)
```
# copy it to ~/.local/bin and add a menu item
./ShapeShiftShaver-x86_64.AppImage --install
# remove both, your settings and disks are kept
~/.local/bin/ShapeShiftShaver.AppImage --uninstall
# only a menu item, for the AppImage where it is now
./ShapeShiftShaver-x86_64.AppImage --add-menu-item
./ShapeShiftShaver-x86_64.AppImage --remove-menu-item
```

### Updating
Replace the file with the new one, or run the new one with `--install` again. [Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) and [AppImageUpdate](https://github.com/AppImageCommunity/AppImageUpdate) can update it in place.

## Good to know
- **Settings:** the AppImages use the same settings as the author's Linux packages, in `~/.config/ShapeShiftShaver` and `~/.config/BasiliskII`. BasiliskII-SSS shares them with other versions of Basilisk II.
- **Speed (PC only):** ShapeShiftShaver contains two engines. The faster one needs memory at address 0, which Linux does not allow by default. If it is not allowed, the other one starts by itself. The author's README describes how to change this for the whole system, which lowers its security.
- **No FUSE:** if the AppImage does not start for this reason, run it with `--appimage-extract-and-run`.

## Reporting problems
Please report problems with the emulators to [alollini/ShapeShiftShaver](https://github.com/alollini/ShapeShiftShaver/issues), and problems with the AppImages [here](https://github.com/Korkman/shapeshiftshaver-appimage/issues). If you are not sure, report them here. `--version` shows the exact versions. The emulators are built from the author's source without changes, but with older versions of the system libraries than the author's packages.

## Checking a download (optional)
`SHA256SUMS` in the release contains the checksums. The AppImages also have a signed attestation, which shows that they were built by this repository on GitHub:
```
gh attestation verify ShapeShiftShaver-x86_64.AppImage -R Korkman/shapeshiftshaver-appimage
```

## Building your own
See [BUILD.md](BUILD.md).

## AI usage disclosure
_Applies to this repository, which contains scripts to build the AppImages, not to ShapeShiftShaver._

The scripts were written by AI with human guidance and review.
