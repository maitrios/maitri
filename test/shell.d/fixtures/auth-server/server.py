"""A stand-in for GitHub's device flow, maitri's package gateway and the old
GitHub Release, for test/shell.d/auth-test.sh.

State lives in files under the directory given as the first argument, so the
test changes answers between runs without restarting the server:

  poll      one JSON answer per line for /login/oauth/access_token, taken in
            order; the last line repeats
  exchange  "<status> <json>" for /auth/exchange (default: a token for octocat)
  whoami    the status /auth/whoami answers a valid token with (default 200)
  legacy    the status the old GitHub Release answers with (default 200)
  requests  every request, one JSON object per line, written by the server
"""

import base64
import http.server
import json
import os
import sys

STATE = sys.argv[1]
GITHUB_TOKEN = "gho_fixtureGitHubToken0123456789"
MAITRI_TOKEN = "mtr_fixtureMaitriToken0123456789"


def state(name, default=None):
    path = os.path.join(STATE, name)
    if not os.path.exists(path):
        return default
    with open(path) as f:
        return f.read()


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def log_message(self, *args):
        pass

    def record(self, body):
        with open(os.path.join(STATE, "requests"), "a") as log:
            log.write(json.dumps({
                "method": self.command,
                "path": self.path,
                "auth": self.headers.get("Authorization", ""),
                "body": body,
            }) + "\n")

    def reply(self, status, payload=None):
        data = b"" if payload is None else json.dumps(payload).encode()
        self.send_response(status)
        if status == 401:
            self.send_header("WWW-Authenticate", 'Basic realm="maitri"')
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def basic_token(self):
        auth = self.headers.get("Authorization", "")
        if not auth.startswith("Basic "):
            return None
        user, _, password = base64.b64decode(auth[6:]).decode().partition(":")
        return password if user == "maitri" else None

    def handle_any(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length).decode() if length else ""
        self.record(body)
        path = self.path.split("?")[0]

        if path == "/login/device/code":
            return self.reply(200, {
                "device_code": "fixture-device-code",
                "user_code": "WDJB-MJHT",
                "verification_uri": "https://github.com/login/device",
                "expires_in": int(state("expires_in", "900")),
                "interval": 1,
            })
        if path == "/login/oauth/access_token":
            lines = (state("poll", "") or "").splitlines()
            count = int(state("poll-count", "0"))
            with open(os.path.join(STATE, "poll-count"), "w") as f:
                f.write(str(count + 1))
            answer = lines[min(count, len(lines) - 1)] if lines else '{"error":"authorization_pending"}'
            return self.reply(200, json.loads(answer))
        if path == "/auth/exchange":
            status, _, payload = (state("exchange") or "").partition(" ")
            if status:
                return self.reply(int(status), json.loads(payload))
            if json.loads(body or "{}").get("github_token") != GITHUB_TOKEN:
                return self.reply(401, {"error": "bad_github_token"})
            return self.reply(200, {"token": MAITRI_TOKEN, "login": "octocat",
                                    "expires_at": "2027-06-30T00:00:00Z", "orgs": ["k7lab", "maitrios"]})
        if path == "/auth/whoami":
            if self.basic_token() != MAITRI_TOKEN:
                return self.reply(401, {"error": "unauthorized"})
            status = int(state("whoami", "200"))
            if status != 200:
                return self.reply(status, {"error": "revoked"})
            return self.reply(200, {"login": "octocat", "expires_at": "2027-06-30T00:00:00Z", "orgs": ["k7lab"]})
        if path == "/auth/revoke":
            return self.reply(204 if self.basic_token() == MAITRI_TOKEN else 401)
        if path.startswith("/legacy/"):
            status = int(state("legacy", "200"))
            return self.reply(status, {} if status < 400 else {"error": "Not Found"})
        return self.reply(404, {"error": "not found"})

    do_GET = handle_any
    do_POST = handle_any


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
print(f"port {server.server_address[1]}", flush=True)
server.serve_forever()
