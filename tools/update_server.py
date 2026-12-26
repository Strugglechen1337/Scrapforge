"""Answers like the releases of GitHub do, with files from a folder. For trying out the updater.

update_server.py FOLDER TAG [HOST]   HOST is the name the game reaches this computer under.
"""
import hashlib
import json
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PORT = 8123
folder, tag = Path(sys.argv[1]), sys.argv[2]
base = "http://%s:%d" % (sys.argv[3] if len(sys.argv) > 3 else "127.0.0.1", PORT)
files = {f.name: f for f in folder.iterdir() if f.suffix in (".zip", ".apk")}


def digest(path):
    with open(path, "rb") as file:
        return "sha256:" + hashlib.file_digest(file, "sha256").hexdigest()


release = json.dumps({
    "tag_name": tag,
    "html_url": "https://github.com/Strugglechen1337/Scrapforge/releases/tag/" + tag,
    "body": "Ein Probelauf für den Updater.",
    "assets": [{"name": n, "size": f.stat().st_size, "digest": digest(f), "browser_download_url": base + "/dl/" + n} for n, f in files.items()],
}).encode()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def answer(self, code, headers, body=b""):
        self.send_response(code)
        for name, value in {"Content-Length": len(body), **headers}.items():
            self.send_header(name, str(value))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        kind, _, name = self.path.lstrip("/").partition("/")
        if self.path == "/latest.json":
            self.answer(200, {}, release)
        elif kind == "dl" and name in files:
            self.answer(302, {"Location": base + "/file/" + name})
        elif kind == "file" and name in files:
            first, last = map(int, re.match(r"bytes=(\d+)-(\d+)", self.headers["Range"]).groups())
            with open(files[name], "rb") as file:
                file.seek(first)
                body = file.read(last - first + 1)
            self.answer(206, {"Content-Range": "bytes %d-%d/%d" % (first, last, files[name].stat().st_size)}, body)
        else:
            self.answer(404, {})


print("ready", tag, list(files), flush=True)
ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
