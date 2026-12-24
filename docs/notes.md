# Notes

## Boot path
`rc.local` mounts `mtd6` on `/usr` and `mtd5` on `/etc/jffs2`, then runs `/usr/sbin/service.sh`.
With `/mnt/wifitest` on the SD card, `service.sh` runs the card's script instead of the vendor app.
No boot script runs code from `/etc/jffs2`, so persistence needs a new `/usr` image.

## Space
The stock image is 3.17 MB of 3.7 MB. Removing `anyka_ipc` and the demos makes room for the RTSP
server, ONVIF and their libraries (result: 3.05 MB). The web server and its TLS libraries do not fit.
The RTSP server was first run from `/tmp` against the flash libraries, before any flashing.

## Failure: first image did not join Wi-Fi
The first script ran `wpa_supplicant -c /etc/jffs2/wpa_supplicant.conf`. That file holds **no
network**: the SSID and password are in `anyka_cfg.ini`, `[wireless]`, and the vendor scripts add
them afterwards with `wpa_cli`. The camera booted but never appeared on the network. Booting again
from the SD card recovered it, because that path was left untouched. The fix writes a temporary
config from `anyka_cfg.ini`, and was tested on the camera before the second flash.

## Why `sdio_wifi.ko` is not loaded
The stock `wifi_driver.sh` loads it, but the SD hack works with `otg-hs.ko` and `8188fu.ko` only.

## Telnet
Login takes several seconds on this camera. Automation needs a generous timeout, or it disconnects
before the command is sent. `/etc/shadow` links to `/etc/jffs2/shadow`, so a password set with
`passwd` survives reboots.

## Night vision
Without the SD scripts the IR LEDs turned on at dusk but the picture stayed black: the RTSP server
drives the LED but the IR-cut filter stayed in front of the sensor. `local_start.sh` now pulses
`/sys/user-gpio/gpio-ircut_a` (night) or `gpio-ircut_b` (day) whenever `/var/run/vday` changes.

## Flashing without the SD card
Stop the loops started by `local_start.sh`, stop the programs running from `/usr`, unmount it
lazily and write. `flash_tool` and the shell tools live outside `/usr`. Done once successfully.
