"""Receive one file from the camera.

Host:    python3 tools/backup_recv.py backup/mtd6.bin
Camera:  cat /dev/mtd6ro | nc HOST_IP 9998
Then compare md5sum on both sides.
"""
import hashlib
import os
import socket
import sys

os.umask(0o077)  # flash dumps contain the Wi-Fi password
server = socket.socket()
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("", 9998))
server.listen(1)
conn, _ = server.accept()
digest = hashlib.md5()
with open(sys.argv[1], "wb") as out:
    while chunk := conn.recv(65536):
        out.write(chunk)
        digest.update(chunk)
print(sys.argv[1], os.path.getsize(sys.argv[1]), "bytes, md5", digest.hexdigest())
