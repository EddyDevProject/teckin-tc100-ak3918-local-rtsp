#!/bin/sh
# Avvio solo locale: Wi-Fi, telnet, RTSP, ONVIF. Niente cloud.
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
export TZ='CET-1CEST,M3.5.0,M10.5.0/3'
echo 1 > /proc/sys/vm/overcommit_memory
busybox watchdog -t 2 -T 5 /dev/watchdog

insmod /usr/modules/otg-hs.ko
sleep 1
insmod /usr/modules/8188fu.ko
i=0
while [ ! -d /sys/class/net/wlan0 ] && [ $i -lt 10 ]; do sleep 1; i=$((i+1)); done
ifconfig wlan0 up
# Nome e password della rete stanno in anyka_cfg.ini, sezione [wireless]
wifi_value() {
	awk -v k="$1" '/^\[/{s=($0 ~ /^\[wireless\]/)} s && $0 ~ "^"k"[ \t]*=" {sub(/^[^=]*=[ \t]*/,""); sub(/[ \t\r]+$/,""); if ($0 ~ /^".*"$/) $0=substr($0,2,length($0)-2); print; exit}' /etc/jffs2/anyka_cfg.ini
}
WSSID=$(wifi_value ssid)
WPASS=$(wifi_value password)
(umask 077
 printf 'ctrl_interface=/var/run/wpa_supplicant\nnetwork={\n\tssid="%s"\n\tscan_ssid=1\n' "$WSSID"
 if [ -n "$WPASS" ]; then printf '\tpsk="%s"\n' "$WPASS"; else printf '\tkey_mgmt=NONE\n'; fi
 printf '}\n') > /tmp/wpa.conf
wpa_supplicant -B -iwlan0 -Dwext -c /tmp/wpa.conf
udhcpc -i wlan0 -b -x hostname:TECKIN_TC100
busybox ntpd -p time.google.com
telnetd

# formato del file: utente:password
AUTH=$(cat /etc/jffs2/rtsp.auth 2>/dev/null)
(cd /tmp && while true; do
	v4l2rtspserver -c -Q 20 video0,audio0 video1,audio1 ${AUTH:+-U "$AUTH"} -P 554 >/dev/null 2>&1
	sleep 5
done) &
monvifd -p 8081 -r 554 -en2 1 -hwn AK3918 -vnn Anyka -dn Teckin -mod TC100 \
	-rp1 video0_unicast -vw1 1280 -vh1 720 -vc1 H265 -vcb1 1500 -fps1 16 \
	-rp2 video1_unicast -vw2 352 -vh2 200 -vc2 H264 -vcb1 250 -fps1 8 >/dev/null 2>&1 &

# Il server video accende il LED infrarosso ma non sposta il filtro davanti al sensore:
# lo si muove qui ogni volta che cambia /var/run/vday (1 = giorno, 0 = notte)
ircut_pulse() {
	echo 0 > /sys/user-gpio/gpio-ircut_a
	echo 0 > /sys/user-gpio/gpio-ircut_b
	echo 1 > /sys/user-gpio/gpio-ircut_$1
	sleep 1
	echo 0 > /sys/user-gpio/gpio-ircut_$1
}
(last=
while true; do
	day=$(cat /var/run/vday 2>/dev/null)
	if [ -n "$day" ] && [ "$day" != "$last" ]; then
		sleep 3
		if [ "$day" = 1 ]; then ircut_pulse b; else ircut_pulse a; fi
		last=$day
	fi
	sleep 5
done) &

(sleep 60; { date; ifconfig wlan0; wpa_cli -iwlan0 status | grep -E 'wpa_state|ip_address'; ps | grep -E '[v]4l2|[m]onvifd|[t]elnetd|[u]dhcpc' | sed 's/-U [^ ]*/-U ***/'; } > /etc/jffs2/boot.log 2>&1) &
