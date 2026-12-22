"""Make the stock /usr/sbin/service.sh start local_start.sh instead of the vendor app."""
import sys

path = sys.argv[1]
s = open(path, "rb").read()


def once(needle):
    if s.count(needle) != 1:
        sys.exit(f"unexpected service.sh: {needle!r} found {s.count(needle)} times")
    return s.index(needle)


start = once(b"\t\tdaemon\n")
end = s.index(b"\n", s.index(b'echo "start net service......"', start)) + 1
s = s[:start] + b"\t\t/usr/sbin/local_start.sh\n" + s[end:]

cond = b"&& [ $AGING_TEST = 0 ];then"
once(cond)
s = s.replace(cond, b"&& [ $AGING_TEST = 0 ] && [ ! -x /usr/sbin/local_start.sh ];then")
open(path, "wb").write(s)
