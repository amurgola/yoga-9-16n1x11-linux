# Kernel and NVIDIA driver patches

The laptop runs [Omarchy's](https://github.com/omacom/omarchy-pkgs) `linux-omarchy-aarch64` kernel
(7.3 series), which carries the N1X platform support (MediaTek platform, FF-A EC, power wrapper,
audio, USB4 and more). That work is theirs and NVIDIA's and is not copied here. These three patches
are what this machine needs on top.

The patch numbers are the ones used when they were written; the current local build is Omarchy
7.3.6-1 with NVIDIA 620.70.06.

| Patch | Applies to | Purpose |
|---|---|---|
| `1116-ACPI-OSI-...Yoga-9-2-in-1-16N1X11.patch` | kernel | Adds the 83N7 to the list of machines that must not be told the OS is "Windows 2022". Without it the firmware hides the power controller and the keyboard, touchpad, audio, USB4 and EC never power on. The same effect without the patch: `acpi_osi="!Windows 2022"` on the kernel command line. |
| `1117-ACPI-processor-...firmware-disabled-platform-_LPI-states.patch` | kernel | Lets suspend-to-idle use the deep idle states the firmware marks as disabled (it enables them only for Windows). Sleep draw drops from about 5.5 W to about 1.0 W. |
| `nvidia-0010-let-the-n1x-gpu-suspend-again.patch` | NVIDIA open kernel modules 620.70.06 | Driver 620 lists the N1X GPU (GB20B / GB20C) as "power management unsupported", so every suspend is refused (`NVRM: PM suspend notifier failed: 0x56`). This removes the two chips from that list, as in 615. Still needed with 620.73.04. |

| `1194-i2c-mt65xx-take-the-bus-speed-from-the-ACPI-tables.patch` | kernel | The I2C controller driver ignored the bus speeds the firmware declares and ran every bus at 100 kHz. The touchpad shares a bus with the sensor hub, whose long reports then blocked it for 25 ms at a time: the pointer hitched several times a second. With the patch the buses run at 400 kHz (1 MHz for the touchscreen) and the worst touchpad gap drops from 30 ms to under 15 ms. |
| `nvidia-0011-oled-edp-luminance-range-parameters.patch` | NVIDIA open kernel modules, on top of Omarchy's NVIDIA patch series | Raises the OLED brightness ceiling from 400 to the panel's 500 nits and makes the range a module parameter. See `config/display/`. |

NVIDIA 620.85.02 no longer lists the N1X GPU as "power management unsupported", so
`nvidia-0010` is only needed up to 620.73.04.

Also required and already upstream in NVIDIA's kernel tree: the FF-A `notify_id` fix
(NVIDIA/NV-Kernels #653, by David Cemin). Without it EC notifications (lid, UCSI) are lost.

## Other boot requirements

- Kernel 7.3.6 only: `nvme.quirks=1e0f:0030:simple_suspend` on the command line (KIOXIA SSD of this
  unit; use your drive's PCI vendor:device). Since 7.3.6 the NVMe drive is no longer shut down for
  suspend-to-idle on this platform, and sleep draw rises from about 1 W to about 14 W. Omarchy's
  kernel fixes this for the Surface Laptop Ultra and the ASUS ProArt P16 (omarchy-pkgs #4271, #4462),
  not yet for the 83N7. Confirmed over a 10.6 h night: 0.95 W.
- For the NPU: `n1x_npu_dma`, see `npu/`.
- Kernel command line: `cma=256M` (the camera's capture buffers and the NVIDIA driver share the CMA
  pool) and, unless patch 1116 is applied, `acpi_osi="!Windows 2022"`.
- NVIDIA driver 620.70.06 raises the SoC power limit this firmware applies from 35 W (driver 615) to 70 W.
  If the laptop is booted on the charger the limit reads 45 W until the charger is replugged.
- Flatpak applications need the NVIDIA GL extension that matches the driver
  (`org.freedesktop.Platform.GL.nvidia-620-70-06`). x86 games running through FEX broke on native
  Wayland with 620; `--display-driver x11` works.
- Do not let a full system upgrade replace the kernel or the NVIDIA packages with repository builds
  that lack these patches (`IgnorePkg` in `/etc/pacman.conf`).
