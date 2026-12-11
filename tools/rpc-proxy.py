#!/usr/bin/env python3
"""Local RPC proxy for gnokey behind POST-dropping egress proxies.

gnokey talks JSON-RPC over HTTP POST. Some sandboxed environments route
HTTPS through an egress proxy that drops POST bodies, so direct calls
fail. This proxy accepts gnokey's POSTs on localhost and re-issues them
upstream as Tendermint2 GET requests (``/abci_query?path=...``,
``/broadcast_tx_commit?tx=0x...``), which pass through.

    python3 tools/rpc-proxy.py &   # 127.0.0.1:26659
    gnokey query bank/balances/<g1> -remote http://127.0.0.1:26659
    gnokey maketx addpkg ... -remote http://127.0.0.1:26659 <key>

Upstream defaults to a public Onyx full node; override with
GNO_RPC_TARGET (e.g. https://rpc.onyx.testnets.gno.land). Signing
happens locally in gnokey; this proxy only forwards RPC calls and
never sees keys or mnemonics. Re-broadcasting the same signed tx is
harmless (same hash), so retries are safe.
"""

import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TARGET = os.environ.get(
    "GNO_RPC_TARGET", "https://gnoland-onyx-rpc.hazennetworksolutions.com"
).rstrip("/")
PORT = int(os.environ.get("GNO_RPC_PROXY_PORT", "26659"))


def get_url(method, params):
    q = {}
    for k, v in (params or {}).items():
        if v is None:
            continue
        q[k] = json.dumps(v) if isinstance(v, (str, list, dict, bool)) else str(v)
    qs = urllib.parse.urlencode(q)
    return f"{TARGET}/{method}" + (f"?{qs}" if qs else "")


def fetch(url):
    last = None
    for attempt in range(5):
        try:
            req = urllib.request.Request(url, method="GET", headers={"User-Agent": "curl/8.5.0", "Accept": "*/*"})
            with urllib.request.urlopen(req, timeout=20) as resp:
                return resp.status, resp.read()
        except urllib.error.HTTPError as exc:
            last = exc
            if exc.code < 500:
                return exc.code, exc.read()
            time.sleep(1 + attempt)
        except Exception as exc:  # noqa: BLE001
            last = exc
            time.sleep(1 + attempt)
    raise last


def fetch_post(body):
    last = None
    for attempt in range(4):
        try:
            req = urllib.request.Request(
                TARGET, data=body, method="POST",
                headers={"User-Agent": "curl/8.5.0",
                         "Content-Type": "application/json"},
            )
            with urllib.request.urlopen(req, timeout=25) as resp:
                return resp.status, resp.read()
        except urllib.error.HTTPError as exc:
            last = exc
            if exc.code < 500:
                return exc.code, exc.read()
            time.sleep(1 + attempt)
        except Exception as exc:  # noqa: BLE001
            last = exc
            time.sleep(1 + attempt)
    raise last


class Handler(BaseHTTPRequestHandler):
    def _reply(self, status, data):
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        try:
            status, data = fetch(TARGET + self.path)
            self._reply(status, data)
        except Exception as exc:  # noqa: BLE001
            self._reply(502, json.dumps({"error": str(exc)}).encode())

    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else b""
        try:
            rpc = json.loads(body or b"{}")
            method, params = rpc.get("method", ""), rpc.get("params") or {}
            sys.stderr.write(f"rpc-proxy: {method}\n")
            try:
                status, data = fetch_post(body)
            except Exception:  # noqa: BLE001 - fall back to GET translation
                status, data = fetch(get_url(method, params))
            # GET replies carry an empty id; restore the request id.
            try:
                resp = json.loads(data)
                resp["id"] = rpc.get("id")
                data = json.dumps(resp).encode()
            except Exception:  # noqa: BLE001
                pass
            self._reply(status, data)
        except Exception as exc:  # noqa: BLE001
            sys.stderr.write(f"rpc-proxy error: {exc}\n")
            self._reply(502, json.dumps({"error": str(exc)}).encode())

    def log_message(self, fmt, *args):
        pass


if __name__ == "__main__":
    print(f"rpc-proxy: http://127.0.0.1:{PORT} -> {TARGET} (POST->GET)", file=sys.stderr)
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
