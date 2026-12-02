# Linux on the Surface Laptop 7 (ARM)

Community notes for getting Linux working on the Surface Laptop 7 (ARM).

**Disclaimer:** Surface Laptop 7 Linux support is highly experimental. Many of these fixes are quite hacky and may cause unpredictable behavior. Use at your own risk.

## What's working

| **Feature**               | **Working?** | **Notes**                                                                                                                                                  |
|---------------------------|:------------:|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| NVMe                      |       ✅      |                                                                                                                                                            |
| Graphics                  |       ✅      | Requires firmware                                                                                          |
| Backlight                 |       ✅      |                                                                                                                                                    |
| USB                       |   ✅  | USB-A and USB-C ports are working. Have not tested USB over Surface Connector              |
| USB-C display output      |       ✅      |        [#11](https://github.com/bryce-hoehn/linux-surface-laptop-7/issues/11)                                                                                                                                                    |
| Wi-Fi                     |       ✅      | Requires firmware and either the ELLX prebuilt kernel or the manual rfkill patch below        |
| Bluetooth                 |       ✅      |  Requires firmware [#6](https://github.com/giantdwarf17/linux-surface-laptop-7/issues/6)                                                                                                                                                          |
| Audio                     |       ✅      |  [#2](https://github.com/giantdwarf17/linux-surface-laptop-7/issues/2) |
| Touchscreen               |       ⚠️      | 13.8" units with the GTCH (HID-over-SPI) panel: works with an `spi-hid` driver, a device tree overlay on spi10 and [iptsd](https://github.com/alex-lentz/iptsd) (the same daemon the touchpad uses; the ELLX package works unchanged), see [romulus13 overlay](https://github.com/ilnmors/surface-laptop7-debian/blob/main/drivers/files/touchscreen/spi-gtch/romulus13-gtch-spi.dtso) and [notes](https://github.com/ilnmors/surface-laptop7-debian/blob/main/drivers/files/touchscreen/spi-gtch/README.md). Otherwise [#13](https://github.com/bryce-hoehn/linux-surface-laptop-7/issues/13) |
| Touchpad               |       ✅     |     Works with the ELLX `iptsd` package - custom calibration may be required, see below.             |
| Keyboard             |       ✅      |                                                                                        |
| Lid switch/suspend        |       ✅      | https://github.com/giantdwarf17/linux-surface-laptop-7/issues/7#issuecomment-2750000739                                                                                                                                      |
| Camera |       ✅      |    Requires device tree patches [0004](patches/outgoing/ov02c10/0004-OV02C10-camera-device-tree.patch) & [0005](patches/outgoing/ov02c10/0005-OV02C10-camera-metadata.patch) - [#4](https://github.com/giantdwarf17/linux-surface-laptop-7/issues/4) — see [config/OV02C10-camera](config/OV02C10-camera/) for libcamera tuning |
| RTC |  ✅  | https://github.com/giantdwarf17/linux-surface-laptop-7/issues/8 |

> [!WARNING]
> Without installing the firmware, many hardware components will be broken!

## Quick Start

Tested working on the [Ubuntu concept image](https://people.canonical.com/~platform/images/ubuntu-concept/) for Ubuntu 26.04. The easiest setup right now is the community-maintained ELLX prebuilts for the Surface Laptop 7 X1 Elite at <https://public.hgci.org/software/ELLX/>. They are built for Ubuntu 26.04 and should also work on Debian.

These prebuilts currently cover:
* Wi-Fi
* Bluetooth
* Trackpad
* GPU

> [!IMPORTANT]
> Keep your Windows install if you can. If the trackpad gets into a bad state, the easiest known reset right now is to reboot into Windows and then back into Linux. Alternatively hold the power button down until you hit the black screen with the white windows logo (roughly 15-20 seconds), then boot into linux.

Steps:
* Allocate disk partition space for dual booting (**highly recommended** with bleeding-edge unsupported Linux).
* Install [Ventoy](https://www.ventoy.net/en/download.html) to a USB and drag and drop the ISO afterwards. Ventoy is required to enable keyboard support in GRUB.
* Reboot, select the ISO with Ventoy, and install Ubuntu.
* Download the latest matching kernel packages from `https://public.hgci.org/software/ELLX/kernels/`. At the time of writing these are:
  * `kernels/7.0.0-rc4-11/linux-headers-7.0.0-rc4+_7.0.0~rc4-gc0ce08f6e526-42_arm64.deb`
  * `kernels/7.0.0-rc4-11/linux-image-7.0.0-rc4+_7.0.0~rc4-gc0ce08f6e526-42_arm64.deb`
* Install the kernel packages:

```bash
sudo apt install ./*.deb
```

* Install the firmware from `surface-laptop-7-firmware/proprietary-firmware.tar.gz`:

```bash
sudo tar -xf proprietary-firmware.tar.gz -C /
```

* Install `iptsd` from [iptsd/alex-lentz_iptsd/iptsd_3.1.0-1_arm64.deb](https://public.hgci.org/software/ELLX/iptsd/alex-lentz_iptsd/) and reboot.
* Calibrate the trackpad: 
```bash
# Take note of your hidraw# - most commonly hidraw1
sudo ./etc/scripts/iptsd-foreach -t touchpad -- echo {}
# Calibrate using the hidraw# from the previous command
sudo iptsd-calibrate /dev/<YOUR_HIDRAW#>
# Track your finger _everywhere_ around the trackpad. Ctrl+C -> configuration should be saved.
```
* Lastly, if you notice any problems recovering the trackpad or graphics after resuming from sleep, check out these useful fixes [here](https://public.hgci.org/software/ELLX/fixes/)

Sources:
* ELLX kernel source: <https://github.com/ProgrammerIn-wonderland/ELLX-Kernel>
* ELLX prebuilts / fixes: <https://public.hgci.org/software/ELLX>
* `iptsd` source: <https://github.com/alex-lentz/iptsd>

> [!NOTE]
> Trackpad support is much better with this setup, but suspend can still leave it in a broken state.

## Manual Wifi / Kernel Setup

If you want to build the kernel yourself instead of using the ELLX prebuilts, the older manual notes are below.

* Download and automatically repack board-2.bin by running [fix-board-2-wifi.sh](https://github.com/giantdwarf17/linux-surface-laptop-7/blob/main/fix-board-2-wifi.sh)

```bash
chmod +x fix-board-2-wifi.sh
./fix-board-2-wifi.sh
```

* Build kernel and install [0001-wifi-rfkill-hack.patch](https://github.com/bryce-hoehn/linux-surface-laptop-7/blob/main/patches/0001-wifi-rfkill-hack.patch)
```bash
# Install dependencies
sudo apt install git build-essential fakeroot devscripts equivs flex bison bc libssl-dev libelf-dev dwarves dpkg-dev debhelper rsync kmod cpio fakeroot

# Clone most recent concept kernel
git clone git.launchpad.net/~ubuntu-concept/ubuntu/+source/linux/+git/resolute -b qcom-x1e-7.0
patch -p1 < 0001-wifi-rfkill-hack.patch

# Build & install
fakeroot .debian/rules binary-qcom.x1e
sudo apt install ./*.deb 
sudo reboot
```

## Tips & Tricks

### Factory MAC Addresses
Both the ELLX prebuilds and the manual WiFi/Bluetooth instructions currently make up a random MAC address on each boot. This breaks DHCP reservations and may cause your device to sign out of the WiFi network each boot. An experimental patch is available [here](https://github.com/valeronm/sl7-mac).

### Fixing Firefox crashes
If you experience any issues with Firefox, try switching from snap to the .deb or flatpak package.

# Credits
* [dwhinham](https://github.com/dwhinham) for readme template and patches from Surface Pro 11: https://github.com/dwhinham/linux-surface-pro-11
* [qzed](https://github.com/qzed) from linux-surface: https://github.com/linux-surface/linux-surface
* [ProgrammerIn-wonderland](https://github.com/ProgrammerIn-wonderland) for the precompiled ELLX kernel builds
* [valeronm](https://github.com/valeronm) for the MAC address patch: https://github.com/valeronm/sl7-mac
* all of our contributors / maintainers
* everyone from the ubuntu-concept issue thread: https://bugs.launchpad.net/ubuntu-concept/+bug/2084951
