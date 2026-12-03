# Display: Samsung OLED ATNA60HR06-0

2880x1800, 30-120 Hz, 500 nits SDR full screen, 1100 nits HDR peak (DisplayHDR True Black 1000).

## Brightness ceiling (400 -> 500 nits)

Brightness on this panel is an eDP target luminance written over DPCD. Omarchy's NVIDIA patch for it
maps 0-100 % onto a fixed 20-400 nits, the range of another laptop's panel. Patch
`kernel/patches/nvidia-0011-...` makes the range nvidia-modeset parameters (changeable at run time):

    /sys/module/nvidia_modeset/parameters/edp_luminance_max_nits       (default 500, capped at 600)
    /sys/module/nvidia_modeset/parameters/edp_luminance_min_millinits  (default 0)

It applies on top of Omarchy's NVIDIA patch series, not on NVIDIA's tree alone.

## Lowest step = screen off

The panel keeps a minimum glow of a few nits and has no AUX backlight-enable capability, and Plasma's
lowest brightness step writes 1, not 0. `n1x-blackout.qml` is a small layer-shell overlay that covers
the internal screen in black (unlit on OLED) while the backlight value is 1 or lower.

    install -Dm644 n1x-blackout.qml ~/.local/share/n1x/n1x-blackout.qml
    install -Dm644 n1x-blackout.service ~/.config/systemd/user/n1x-blackout.service
    systemctl --user enable --now n1x-blackout.service

Needs `qml6` and the KDE layer-shell QML module. `qml6 n1x-blackout.qml --test` shows it for 4 s.

## Colour

Linux has no colour profile for this panel by default, so colours are oversaturated. Lenovo's Windows
installation carries factory profiles for it (`TPLCD_4227_*.icm`). They belong to Lenovo and are not
included. The "Native" one is a classic matrix profile that KWin accepts:

    kscreen-doctor output.eDP-1.iccprofile.<path to your copy of TPLCD_4227_Native.icm>

The other variants are MHC2 profiles made for Windows; only the Native one was tried here.

## Refresh rate

120 Hz is the maximum. A 144 Hz custom mode is rejected by the NVIDIA driver, and the sibling panels
of this family in other laptops are all 120 Hz.
