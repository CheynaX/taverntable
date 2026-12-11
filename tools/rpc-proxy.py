#!/usr/bin/env python3
"""Local reverse proxy for the Gno.land Onyx testnet RPC.

Some sandboxed environments route HTTPS through an egress proxy that
curl/Python honour via HTTPS_PROXY, but the Go RPC client inside
gnokey/gno does not, so direct calls fail with a TLS handshake error.
Run this proxy, then point gnokey/gno at http://127.0.0.1:26657:

    python3 tools/rpc-proxy.py &
    gnokey query bank/balances/<g1-address> -remote http://127.0.0.1:26657
    gno mod download -remote-overrides "gno.land=http://127.0.0.1:26657"

It only forwards JSON-RPC requests to the public testnet RPC; it never
sees keys or mnemonics (signing happens locally in gnokey).
"""

import os
import sys
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TARGET = os.environ.get("GNO_RPC_TARGET", "https://rpc.onyx.testnets.gno.land")
PORT = int(os.environ.get("GNO_RPC_PROXY_PORT", "26657"))


class Handler(BaseHTTPRequestHandler):
    def _forward(self, method):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else None
        req = urllib.request.Request(
            TARGET + self.path,
            data=body,
            method=method,
            headers={"Content-Type": self.headers.get("Content-Type", "application/json")},
        )
        # The public RPC load balancer intermittently returns 502 from
        # some egress paths; a few retries make queries reliable. Only
        # idempotent reads and signed-tx broadcasts go through here, and
        # re-broadcasting the same signed tx is harmless (same hash).
        last_exc = None
        for attempt in range(8):
            try:
                req = urllib.request.Request(
                    TARGET + self.path,
                    data=body,
                    method=method,
                    headers={"Content-Type": self.headers.get("Content-Type", "application/json")},
                )
                with urllib.request.urlopen(req, timeout=15) as resp:
                    data = resp.read()
                    self.send_response(resp.status)
                    self.send_header("Content-Type", resp.headers.get("Content-Type", "application/json"))
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return
            except urllib.error.HTTPError as exc:
                last_exc = exc
                if exc.code != 502:
                    break
                time.sleep(1 + attempt)
            except Exception as exc:  # noqa: BLE001
                last_exc = exc
                time.sleep(1 + attempt)
        try:
            raise last_exc
        except Exception as exc:  # noqa: BLE001 - report upstream failure as 502
            detail = ""
            if hasattr(exc, "read"):
                try:
                    detail = exc.read()[:300].decode(errors="replace")
                except Exception:
                    pass
            sys.stderr.write(f"rpc-proxy upstream error: {exc} {detail}\n")
            msg = f"rpc-proxy upstream error: {exc}".encode()
            self.send_response(502)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)

    def do_POST(self):
        self._forward("POST")

    def do_GET(self):
        self._forward("GET")

    def log_message(self, fmt, *args):
        sys.stderr.write("rpc-proxy: %s\n" % (fmt % args))


if __name__ == "__main__":
    print(f"rpc-proxy: http://127.0.0.1:{PORT} -> {TARGET}", file=sys.stderr)
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
