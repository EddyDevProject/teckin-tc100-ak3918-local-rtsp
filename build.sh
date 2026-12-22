#!/bin/sh
# Build a new /usr image from YOUR OWN mtd6 dump plus the binaries of the SD hack repo.
# usage: ./build.sh /path/to/mtd6.bin /path/to/TECKIN-TC100-Anyka-AK3918-camera-hacks
set -eu
[ $# -eq 2 ] || { echo "usage: $0 mtd6.bin hack_repo_dir" >&2; exit 1; }
MTD6=$1; HACK=$2; HERE=$(cd "$(dirname "$0")" && pwd); W=$HERE/work
PART=3891200   # size of mtd6 in bytes
[ "$(wc -c < "$MTD6")" -eq $PART ] || { echo "unexpected mtd6 size" >&2; exit 1; }

rm -rf "$W"; mkdir -p "$W"
unsquashfs -no-progress -d "$W/usr" "$MTD6" >/dev/null

# free space: vendor app, demos, cloud updaters
rm -f "$W"/usr/bin/anyka_ipc "$W"/usr/bin/ak_*_demo "$W"/usr/sbin/ota.sh \
      "$W"/usr/sbin/ota_nooie.sh "$W"/usr/lib/libwolfmqtt.so*

cp "$HACK/bin/v4l2rtspserver" "$HACK/bin/monvifd" "$W/usr/bin/"
for l in libliveMedia libgroupsock libBasicUsageEnvironment libUsageEnvironment libmpi_venc_ex; do
	cp "$HACK/lib/$l.so" "$W/usr/lib/"
done
cp "$HERE/scripts/local_start.sh" "$W/usr/sbin/"
chmod 755 "$W/usr/sbin/local_start.sh" "$W/usr/bin/v4l2rtspserver" "$W/usr/bin/monvifd"
python3 -I "$HERE/tools/patch_service.py" "$W/usr/sbin/service.sh"

mksquashfs "$W/usr" "$W/usr.sqsh" -comp xz -b 131072 -all-root -no-xattrs -noappend -no-progress >/dev/null
python3 -I - "$W/usr.sqsh" "$W/usr_padded.bin" $PART <<'PY'
import sys
data, size = open(sys.argv[1], "rb").read(), int(sys.argv[3])
if len(data) > size:
    sys.exit(f"image too big: {len(data)} > {size}")
open(sys.argv[2], "wb").write(data + b"\xff" * (size - len(data)))
print(f"image: {len(data)} of {size} bytes")
PY
echo "output: $W/usr_padded.bin"
