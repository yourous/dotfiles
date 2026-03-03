#!/usr/bin/env python3
"""
Comimaru sign-in automation via Chrome DevTools Protocol (CDP).

Usage:
    python3 signin_automation.py [email] [password]

Requires Chrome running with --remote-debugging-port=9222.
"""

import json
import os
import subprocess
import sys
import time
import threading
import base64
import requests
import websocket

EMAIL = sys.argv[1] if len(sys.argv) > 1 else "test@example.com"
PASSWORD = sys.argv[2] if len(sys.argv) > 2 else "hogehoge39"
SCREENSHOT_PATH = "/tmp/signin-screenshot.png"
SIGN_IN_URL = "http://local.comimaru.com/sign-in"
CDP_HOST = "http://localhost:9222"


class CDP:
    def __init__(self, ws_url):
        self._id = 0
        self._results = {}
        self._lock = threading.Lock()
        self._ws = websocket.WebSocketApp(
            ws_url,
            on_message=self._on_message,
            on_error=self._on_error,
        )
        t = threading.Thread(target=self._ws.run_forever, daemon=True)
        t.start()
        time.sleep(0.5)

    def _on_message(self, ws, raw):
        msg = json.loads(raw)
        if "id" in msg:
            with self._lock:
                self._results[msg["id"]] = msg

    def _on_error(self, ws, error):
        print(f"[CDP error] {error}", file=sys.stderr)

    def send(self, method, params=None, timeout=10.0):
        self._id += 1
        cmd_id = self._id
        payload = json.dumps({"id": cmd_id, "method": method, "params": params or {}})
        self._ws.send(payload)
        deadline = time.time() + timeout
        while time.time() < deadline:
            with self._lock:
                if cmd_id in self._results:
                    return self._results.pop(cmd_id)
            time.sleep(0.05)
        raise TimeoutError(f"CDP command {method} timed out after {timeout}s")

    def evaluate(self, expression, timeout=10.0):
        result = self.send("Runtime.evaluate", {
            "expression": expression,
            "awaitPromise": True,
            "returnByValue": True,
        }, timeout=timeout)
        if "error" in result:
            raise RuntimeError(f"CDP error: {result['error']}")
        return result.get("result", {}).get("result", {})

    def close(self):
        self._ws.close()


def wait_for_cdp(retries=20, interval=0.5):
    for _ in range(retries):
        try:
            resp = requests.get(f"{CDP_HOST}/json", timeout=2)
            targets = resp.json()
            if targets:
                return targets
        except Exception:
            pass
        time.sleep(interval)
    raise RuntimeError("Chrome CDP not available after waiting.")


def fill_input(cdp, selector, value):
    escaped = value.replace("\\", "\\\\").replace("'", "\\'")
    cdp.evaluate(f"""
        (function() {{
            var el = document.querySelector('{selector}');
            var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
            setter.call(el, '{escaped}');
            el.dispatchEvent(new Event('input', {{ bubbles: true }}));
            el.dispatchEvent(new Event('change', {{ bubbles: true }}));
        }})()
    """)


def current_pathname(cdp):
    r = cdp.evaluate("window.location.pathname")
    return r.get("value", "")


def main():
    print(f"[1/6] Waiting for Chrome CDP on {CDP_HOST}...")
    targets = wait_for_cdp()

    ws_url = next(
        (t["webSocketDebuggerUrl"] for t in targets if t.get("type") == "page"),
        None,
    )
    if not ws_url:
        print("FAIL: No page target found in Chrome.")
        sys.exit(1)

    print("[2/6] Connecting to tab via CDP")
    cdp = CDP(ws_url)

    print(f"[3/6] Navigating to {SIGN_IN_URL}")
    cdp.send("Page.navigate", {"url": SIGN_IN_URL})
    time.sleep(2)

    print(f"[4/6] Filling form — email: {EMAIL}")
    fill_input(cdp, 'input[type="email"]', EMAIL)
    fill_input(cdp, 'input[type="password"]', PASSWORD)
    time.sleep(0.3)

    print("[5/6] Submitting form...")
    cdp.evaluate("document.querySelector('button[type=\"submit\"]').click()")

    deadline = time.time() + 15
    redirected = False
    while time.time() < deadline:
        path = current_pathname(cdp)
        if path and path != "/sign-in":
            print(f"      Redirected to: {path}")
            redirected = True
            break
        time.sleep(0.5)

    if not redirected:
        print("FAIL: Did not redirect from /sign-in within 15 seconds.")
        cdp.close()
        sys.exit(1)

    time.sleep(0.5)

    print(f"[6/6] Taking screenshot -> {SCREENSHOT_PATH}")
    result = cdp.send("Page.captureScreenshot", {"format": "png", "captureBeyondViewport": False})
    img_data = result.get("result", {}).get("data", "")
    if not img_data:
        print("FAIL: Screenshot data was empty.")
        cdp.close()
        sys.exit(1)

    with open(SCREENSHOT_PATH, "wb") as f:
        f.write(base64.b64decode(img_data))

    cdp.close()
    print(f"\nSUCCESS: Signed in as {EMAIL}. Screenshot saved to {SCREENSHOT_PATH}")

    try:
        subprocess.Popen(["open", SCREENSHOT_PATH])
        time.sleep(3)
    finally:
        if os.path.exists(SCREENSHOT_PATH):
            os.remove(SCREENSHOT_PATH)


if __name__ == "__main__":
    main()
