#!/bin/sh
# Re-flash /usr from the running local firmware, no SD card.
# Copy flash_tool, the image (/tmp/usr.bin) and this script to /tmp, then:
#   sh /tmp/do_flash_live.sh MD5_OF_IMAGE >/tmp/flash_result.log 2>&1 </dev/null &
# The network may drop while writing. Do not cut power.
trap '' HUP INT TERM
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
cd /tmp
M=$(md5sum < /tmp/usr.bin | cut -d' ' -f1)
[ "$M" = "$1" ] || { echo "RESULT ABORT image checksum mismatch"; exit 1; }
# stop the background loops of local_start.sh, then the programs running from /usr
for p in $(ps | grep '[l]ocal_start' | awk '{print $1}'); do kill -9 $p; done
killall v4l2rtspserver monvifd 2>/dev/null
umount -l /usr
./flash_tool /tmp/usr.bin /dev/mtd6 > /tmp/flash_tool.log 2>&1
R=$?
D=$(md5sum < /dev/mtd6ro | cut -d' ' -f1)
if [ $R -eq 0 ] && [ "$D" = "$M" ]; then
	echo "RESULT OK $D"
	sleep 60
	sync
	reboot -f
else
	echo "RESULT FAIL rc=$R flash=$D expected=$M"
fi
