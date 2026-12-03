# NPU (DLA) on the 83N7

The NPU of the N1X runs on this laptop with johannhartmann's
[n1x-npu-linux](https://github.com/johannhartmann/n1x-npu-linux) driver. All of the driver, the
runtime and the two kernel patches it needs are that project's work and are not copied here. This
directory holds only what the Yoga needs in addition: the boot-time hand-over between the camera
loader and the NPU driver.

**State (2026-12-03, kernel 7.3.6, project commit def6a3a):**

- The driver starts ("N1X NPU initialized in-kernel", HFRP 1.5) and exposes `/dev/accel/accel0`.
- `./demo-superres` (NVIDIA cuDLA path) passes with the accuracy the project documents for the ASUS
  ProArt P16: max error 0.001584, RMSE 0.000162; 512x512 to 1536x1536 in 0.69 s.
- `./demo-onnx` (the project's generic ONNX provider) runs but returns numerically wrong results for
  all three models here. The MNIST error equals the discrepancy the project documents on the P16, so
  this does not look specific to the Yoga. Use the cuDLA path.
- Camera, IR camera, face login and the NPU work in the same boot. One suspend/resume cycle passed
  (the driver shuts the NPU down and restarts it). Sleep power in this configuration has not been
  measured yet.

## What the Yoga needs that the P16 does not

1. **The secure processor device is shared.** `NVDA8600` is used by the NPU driver and by this
   repository's camera loader (`hw/camera/n1x-ccu-boot`), which hands the camera co-processor
   firmware to it once at boot. The loader goes first, is unbound, and then the NPU driver takes the
   device; the camera firmware keeps running. `n1x-npu-start` and `n1x-npu.service` do this, and
   `n1x-npu.conf` keeps the NPU driver from loading earlier through its ACPI alias.
2. **The camera loader must use mapped memory.** The NPU needs `NVDA8600` and `NVDA200A` in
   translated IOMMU domains. The loader used to pass a raw physical address, which faults there. It
   now takes its buffer from the DMA API when the device is translated (same file, identity path
   unchanged).
3. **Do not translate the audio DSPs.** The project's SMMU patch also lists `NVDA8301`-`NVDA8303`.
   On this laptop those are the audio DSPs used by the SoundWire sound driver, so the local build
   limits the patch to `NVDA200A` and `NVDA8600` and puts it behind a kernel command-line switch
   (`n1x_npu_dma`). The start script checks for that switch; without it nothing changes.
4. **No `/sys/firmware/acpi/platform_profile`.** The demo scripts read it for their report and stop
   if it is missing; make that read optional.
5. **Device access.** The project's udev rule grants the active desktop session access with
   `uaccess`. Install it with a number below 73 (for example `70-n1x-npu.rules`); numbered 99 the
   tag is applied too late and only the `render` group gets access.

## Firmware

Not included, and it must not be redistributed. The driver needs NVIDIA's signed secure-processor
images from the Windows ARM64 display driver; the project's `docs/setup.md` describes the extraction
for the driver version it pins. With Lenovo's driver package the images sit at other offsets. One
detail that cost a boot here: each file the kernel module loads is the 4-byte tag `02 03 0c 00`
followed by the signed container, exactly as the bytes sit in the Windows driver. Without the tag
the module rejects the file (-74) before sending anything.

## Install order

1. Kernel with the project's two patches (see point 3 above), `n1x_npu_dma` on the command line.
2. This repository's camera loader (current version).
3. Build and install the project's module and firmware files as its documentation describes.
4. `install -Dm755 n1x-npu-start /usr/local/lib/n1x/n1x-npu-start`, `n1x-npu.service` to
   `/etc/systemd/system/`, `n1x-npu.conf` to `/etc/modprobe.d/`, then `systemctl enable n1x-npu.service`.

To turn it off again: remove `n1x_npu_dma` from the command line. The service then does nothing and
the camera loader uses its old path.

A bring-up that fails after the driver's handshake keeps the driver loaded and blocks suspend until
the next reboot; the driver allows one start attempt per boot.
