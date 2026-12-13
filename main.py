#!/usr/bin/env python3
"""Street Hustle launcher.

The game itself is a plain web page (index.html) whose settings live in
settings.json. Running this file serves the folder on a private local address
(so the page can read settings.json) and opens it in your web browser; press
Ctrl+C to stop. Two options are used by automatic checks and never open a
visible window (they use a headless Chrome/Chromium/Edge):

  --screenshot <file.png>   draw the page as a player first sees it and save a PNG
  --self-test <file.json>   play the core loop with scripted keys and save results
"""
import functools
import html
import http.server
import threading
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import webbrowser
from pathlib import Path

HERE = Path(__file__).resolve().parent
PAGE = HERE / "index.html"
WINDOW = "1382,998"


def find_browser():
    candidates = [
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Chromium.app/Contents/MacOS/Chromium",
        "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
        "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser",
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ]
    for c in candidates:
        if os.path.exists(c):
            return c
    for name in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser", "microsoft-edge", "msedge", "chrome"):
        p = shutil.which(name)
        if p:
            return p
    return None


def headless(args, timeout=120):
    browser = find_browser()
    if not browser:
        sys.exit("No Chrome, Chromium or Edge found to run the page headless.")
    with tempfile.TemporaryDirectory() as profile:
        cmd = [browser, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
               "--no-default-browser-check", "--allow-file-access-from-files",
               f"--user-data-dir={profile}", f"--window-size={WINDOW}"] + args
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def start_server():
    handler = functools.partial(QuietHandler, directory=str(HERE))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_address[1]}/index.html"


def screenshot(out):
    out = Path(out).expanduser().resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    server, url = start_server()
    try:
        headless(["--virtual-time-budget=3000", f"--screenshot={out}", url])
    finally:
        server.shutdown()
    if not out.exists() or out.stat().st_size == 0:
        sys.exit("The screenshot was not saved.")
    print(f"screenshot saved to {out}")


def self_test(out):
    out = Path(out).expanduser().resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    server, url = start_server()
    try:
        res = headless(["--virtual-time-budget=10000", "--dump-dom", url + "?self-test"])
    finally:
        server.shutdown()
    m = re.search(r'<pre id="self-test-result"[^>]*>(.*?)</pre>', res.stdout, re.S)
    text = html.unescape(m.group(1)).strip() if m else ""
    try:
        result = json.loads(text)
    except ValueError:
        result = {"version": 1, "steps": [
            {"step": s, "passed": False, "detail": "the page did not finish its self-test"} for s in ("move", "act", "hud")]}
    out.write_text(json.dumps(result, indent=2))
    print(json.dumps(result))
    return all(s.get("passed") for s in result.get("steps", []))


def main(argv):
    if "--screenshot" in argv:
        i = argv.index("--screenshot")
        screenshot(argv[i + 1] if i + 1 < len(argv) else "screenshot.png")
        return 0
    if "--self-test" in argv:
        i = argv.index("--self-test")
        return 0 if self_test(argv[i + 1] if i + 1 < len(argv) else "self-test.json") else 1
    server, url = start_server()
    webbrowser.open(url)
    print(f"Street Hustle is running at {url}  (press Ctrl+C to stop)")
    try:
        threading.Event().wait()
    except KeyboardInterrupt:
        pass
    finally:
        server.shutdown()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
