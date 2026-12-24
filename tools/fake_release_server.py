#!/usr/bin/env python3
"""Tiny fake GitHub-Releases server for tools/update_test.gd.

Usage:
  python3 tools/fake_release_server.py --prepare RELEASE_DIR
      Create a fake v99.0.0 release in RELEASE_DIR (Linux + Windows zips
      plus a correct SHA256SUMS.txt), then keep serving it (below).
  python3 tools/fake_release_server.py --dir RELEASE_DIR --port 8917 [--bad]
      Serve an already-prepared release dir. With --bad, the served
      SHA256SUMS.txt is corrupted (first hex digit flipped) so the
      updater's checksum verification must reject the download.

Endpoints mirror what the updater expects from GitHub:
  GET /latest          -> JSON {tag_name, assets[{name, browser_download_url, size}]}
  GET /files/<name>    -> the file bytes
"""
import argparse
import hashlib
import http.server
import json
import pathlib
import socketserver
import zipfile

TAG = "v99.0.0"
FILES = {
    "MimicNightShift.x86_64": "NEW EXE 99\n",
    "MimicNightShift.exe": "NEW EXE 99\n",
    "libsteam_api.so": "NEW STEAM LIB\n",
    "steam_api64.dll": "NEW STEAM LIB\n",
    "libgodotsteam.linux.template_release.x86_64.so": "NEW GODOTSTEAM\n",
    "libgodotsteam.windows.template_release.x86_64.dll": "NEW GODOTSTEAM\n",
    "play.sh": "#!/bin/sh\necho NEW PLAY\n",
    "HOW_TO_RUN.txt": "NEW DOCS\n",
    "GodotSteam-LICENSE.txt": "NEW LICENSE\n",
}
LINUX_NAMES = [
    "MimicNightShift.x86_64",
    "libsteam_api.so",
    "libgodotsteam.linux.template_release.x86_64.so",
    "play.sh",
    "HOW_TO_RUN.txt",
    "GodotSteam-LICENSE.txt",
]
WINDOWS_NAMES = [
    "MimicNightShift.exe",
    "steam_api64.dll",
    "libgodotsteam.windows.template_release.x86_64.dll",
    "HOW_TO_RUN.txt",
    "GodotSteam-LICENSE.txt",
]


def prepare(directory: pathlib.Path) -> None:
    directory.mkdir(parents=True, exist_ok=True)
    sums = []
    for names, suffix in ((LINUX_NAMES, "Linux"), (WINDOWS_NAMES, "Windows")):
        zip_name = f"MimicNightShift-{TAG}-{suffix}.zip"
        zip_path = directory / zip_name
        with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
            for name in names:
                z.writestr(name, FILES[name])
        digest = hashlib.sha256(zip_path.read_bytes()).hexdigest()
        sums.append(f"{digest}  {zip_name}")
    (directory / "SHA256SUMS.txt").write_text("\n".join(sums) + "\n")
    print(f"prepared fake release {TAG} in {directory}", flush=True)


class Handler(http.server.BaseHTTPRequestHandler):
    directory: pathlib.Path = pathlib.Path(".")
    bad = False
    port = 8917

    def log_message(self, fmt, *args):  # keep CI logs readable, not silent
        print("fake-release:", fmt % args, flush=True)

    def _send(self, body: bytes, content_type: str):
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/latest":
            assets = []
            for path in sorted(self.directory.iterdir()):
                if path.is_file():
                    assets.append({
                        "name": path.name,
                        "browser_download_url": f"http://127.0.0.1:{self.port}/files/{path.name}",
                        "size": path.stat().st_size,
                    })
            body = json.dumps({"tag_name": TAG, "assets": assets}).encode()
            self._send(body, "application/json")
            return
        if self.path.startswith("/files/"):
            name = self.path[len("/files/"):]
            path = self.directory / name
            if not path.is_file() or ".." in name or "/" in name:
                self.send_error(404)
                return
            body = path.read_bytes()
            if self.bad and name == "SHA256SUMS.txt" and body:
                first = "0" if chr(body[0]) != "0" else "1"
                body = first.encode() + body[1:]
                print("fake-release: serving CORRUPTED SHA256SUMS.txt", flush=True)
            self._send(body, "application/octet-stream")
            return
        self.send_error(404)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default=".")
    ap.add_argument("--port", type=int, default=8917)
    ap.add_argument("--bad", action="store_true")
    ap.add_argument("--prepare", nargs="?", const=".", default=None,
                    help="create a fake release in this dir, then serve it")
    args = ap.parse_args()

    directory = pathlib.Path(args.prepare) if args.prepare else pathlib.Path(args.dir)
    if args.prepare:
        prepare(directory)
    Handler.directory = directory
    Handler.bad = args.bad
    Handler.port = args.port
    with socketserver.ThreadingTCPServer(("127.0.0.1", args.port), Handler) as httpd:
        httpd.allow_reuse_address = True
        print(f"serving {directory} on http://127.0.0.1:{args.port}/latest bad={args.bad}", flush=True)
        httpd.serve_forever()


if __name__ == "__main__":
    main()
