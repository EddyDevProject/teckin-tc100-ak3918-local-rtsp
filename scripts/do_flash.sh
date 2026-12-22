#!/bin/sh
trap '' HUP INT TERM
cd /tmp
for p in $(ps | grep '[s]ervice-watchdog' | awk '{print $1}'); do kill -9 $p; done
killall crond v4l2rtspserver monvifd lighttpd 2>/dev/null
killall -9 ntpd 2>/dev/null
sleep 3
umount -l /usr
./flash_tool /tmp/usr.bin /dev/mtd6 > /tmp/flash_tool.log 2>&1
R=$?
M=$(md5sum < /dev/mtd6ro | cut -d' ' -f1)
W=$(md5sum < /tmp/usr.bin | cut -d' ' -f1)
if [ $R -eq 0 ] && [ "$M" = "$W" ]; then
	echo "RESULT OK $M"
	sleep 90
	sync
	reboot -f
else
	echo "RESULT FAIL rc=$R flash=$M atteso=$W"
fi
