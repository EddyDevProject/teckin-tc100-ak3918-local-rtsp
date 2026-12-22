#!/bin/sh
# Try the Wi-Fi join of local_start.sh WITHOUT writing flash. Run on the camera, booted from SD:
#   sh /tmp/test_wifi.sh >/tmp/test.out 2>&1 </dev/null &
# The network drops for a while; the camera reboots by itself after about 90 s.
# Result: /etc/jffs2/wifitest.log
trap '' HUP INT TERM
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
killall wpa_supplicant udhcpc 2>/dev/null; sleep 3
ifconfig wlan0 0.0.0.0; ifconfig wlan0 down; sleep 2; ifconfig wlan0 up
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
sleep 30
{ wpa_cli -iwlan0 status | grep -E '^(wpa_state|ip_address)'; } > /etc/jffs2/wifitest.log 2>&1
sleep 45; sync; reboot -f
