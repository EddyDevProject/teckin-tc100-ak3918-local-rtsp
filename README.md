# Teckin TC100 (Anyka AK3918 EV300): local-only firmware, no SD card

Turns a Teckin TC100 into a camera that works only on the local network: password-protected
RTSP, ONVIF and telnet, with no vendor cloud and no SD card. Only the `/usr` partition is rewritten.

> **Risk.** A failed or interrupted flash, or a `/usr` that does not mount, cannot be fixed with
> an SD card: the SD boot hook itself lives in `/usr`. Recovery then needs serial access or an
> SPI programmer. Dump all partitions first. Tested on one unit only.

This repo holds only scripts and notes. It contains no firmware, third-party binaries or credentials.

## Device

| | |
|---|---|
| SoC | AK3918 EV300 (ARM926EJ-S), 64 MB RAM, kernel 3.4.35 |
| Flash | 8 MB SPI NOR, 4 KB erase blocks |
| `mtd4` | rootfs, squashfs |
| `mtd5` | `/etc/jffs2`, the only writable area |
| `mtd6` | `/usr`, squashfs, 3891200 bytes (**the one rewritten here**) |

## Result

| Feature | Without SD |
|---|---|
| RTSP `video0_unicast` (HEVC + AAC, 1920x1080) | works |
| RTSP `video1_unicast` (H.264, 640x360) | works |
| RTSP password | enforced |
| Date/time overlay (Europe/Rome) | works |
| Night vision (IR LEDs and IR-cut filter) | night works; automatic return to day not yet observed |
| ONVIF, port 8081 | answers device information |
| Telnet | works |
| Web UI, vendor app and cloud | removed |

## Needed

- [The SD hack](https://github.com/ThatUsernameAlreadyExist/TECKIN-TC100-Anyka-AK3918-camera-hacks),
  on a card in the camera: first access, and the source of `v4l2rtspserver`, `monvifd` and their libraries.
- A static ARM `flash_tool`, built from `src/ak_rtsp/flash_tool.c` in
  [FluxAlchemist/LSC_AK3918AV130_cam_custom_firmware](https://github.com/FluxAlchemist/LSC_AK3918AV130_cam_custom_firmware) (MIT).
- On the host: `squashfs-tools`, Python 3.8+.

## Steps

1. **Boot from the SD hack**, then start telnet from its web UI. Change the default password with `passwd`.
2. **Back up all partitions** (`mtd0` to `mtd6`) with `tools/backup_recv.py`; check every md5.
3. **Set the RTSP login** on the camera:
   `printf 'user:password' > /etc/jffs2/rtsp.auth; chmod 600 /etc/jffs2/rtsp.auth`.
   Without this file the stream has no password.
4. **Build:** `./build.sh backup/mtd6.bin /path/to/hack-repo`
5. **Test Wi-Fi first:** copy `scripts/test_wifi.sh` to the camera and follow its header.
6. **Flash, with the camera booted from SD:** copy `flash_tool`, `work/usr_padded.bin` (as `/tmp/usr.bin`)
   and `scripts/do_flash.sh` to `/tmp`, check md5, then
   `sh /tmp/do_flash.sh >/tmp/flash_result.log 2>&1 </dev/null &`.
   Do not cut power. It reboots 90 s after `RESULT OK`.
7. **Unplug, remove the SD, plug in,** wait two minutes. A boot log is written to `/etc/jffs2/boot.log`.

To flash again later there is no need for the SD: use `scripts/do_flash_live.sh` (see its header).

To copy a file to the camera: there `nc -l -p 9999 > /tmp/name`, on the host `nc CAMERA_IP 9999 < name`.

## Known limits

- ONVIF advertises 1280x720 and 352x200 while the streams are 1920x1080 and 640x360.
- The reset button probably no longer does anything (the vendor daemon is not started; not tested).
- Re-inserting the SD hack card boots it again and resets the telnet password to the card's value.
- Time zone and NTP server are hard-coded in `scripts/local_start.sh`.

See [docs/notes.md](docs/notes.md) for how this was worked out, including what failed.
The sister project for the LSC camera is
[lsc-ak3918av130-telnet-rtsp-auth](https://github.com/EddyDevProject/lsc-ak3918av130-telnet-rtsp-auth).
