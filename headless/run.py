"""Run takeoff-engine (fork of OpenTakeoff) headless: the local service with its MCP transport on standard streams."""
import argparse
from http.client import HTTPConnection
import json
import os
from pathlib import Path
import secrets
import signal
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT / "backend" / "local_server.py"


def local_request(port, token, method, path):
    conn = HTTPConnection("127.0.0.1", port, timeout=2)
    try:
        conn.request(method, path, headers={"X-OTP-Local-Token": token})
        response = conn.getresponse()
        return response.status, json.load(response)
    finally:
        conn.close()


def wait_ready(server, port, token):
    deadline = time.monotonic() + 90
    while time.monotonic() < deadline:
        if server.poll() is not None:
            raise SystemExit(f"FastAPI exited during startup ({server.returncode}).")
        try:
            status, body = local_request(port, token, "GET", "/api/mcp/hello")
            if status == 200 and body.get("app") == "opentakeoff":
                return
        except OSError:
            pass
        time.sleep(0.25)
    raise SystemExit("FastAPI did not start within 90 seconds.")


def stop(child):
    if child.poll() is None:
        child.terminate()
        try:
            child.wait(timeout=7)
        except subprocess.TimeoutExpired:
            child.kill()
            child.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("transport", nargs="?", choices=("stdio", "http"), default="stdio")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("port must be between 1 and 65535")
    token = os.getenv("OTP_LOCAL_TOKEN") or secrets.token_urlsafe(32)
    if args.transport == "http" and not os.getenv("OTP_LOCAL_TOKEN"):
        parser.error("HTTP mode requires OTP_LOCAL_TOKEN for the caller")
    command = [sys.executable, str(BACKEND), "--port", str(args.port)]
    with tempfile.TemporaryDirectory(prefix="opentakeoff-job-") as job:
        # Forward only local job configuration to the service and its workers.
        env = {name: os.environ[name] for name in
               ("PATH", "HOME", "LANG", "PYTHONUNBUFFERED", "PYTHONDONTWRITEBYTECODE",
                "OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "OTP_OCR_MODEL_DIR",
                "OPENTAKEOFF_ONE_CLICK") if name in os.environ}
        env.update(OTP_HEADLESS="1", OTP_REQUIRE_SIGN_IN="0", OPENTAKEOFF_NO_BROWSER="1", OTP_LOCAL_TOKEN=token,
                   SPLINE_SESSION_SECRET=secrets.token_urlsafe(32), OTP_SECRET_KEY=secrets.token_hex(32),
                   SPLINE_WORKSPACE=os.getenv("SPLINE_WORKSPACE") or str(Path(job) / "workspace"),
                   OPENTAKEOFF_HOME=str(Path(job) / "home"))

        def interrupted(signum, _frame):
            raise SystemExit(128 + signum)

        signal.signal(signal.SIGTERM, interrupted)
        with subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=sys.stderr, env=env) as server:
            try:
                wait_ready(server, args.port, token)
                if args.transport == "http":
                    return server.wait()
                status, body = local_request(args.port, token, "POST", "/api/mcp/connect")
                if status != 200 or not body.get("token"):
                    raise SystemExit(f"Could not mint the job's agent token (HTTP {status}).")
                env.update(OPENTAKEOFF_URL=f"http://127.0.0.1:{args.port}", OPENTAKEOFF_AGENT_TOKEN=body["token"])
                with subprocess.Popen(["node", str(ROOT / "mcp/index.js")], env=env) as mcp:
                    try:
                        while mcp.poll() is None and server.poll() is None:
                            time.sleep(0.1)
                        return mcp.returncode if mcp.returncode is not None else 1
                    finally:
                        stop(mcp)
            finally:
                stop(server)


if __name__ == "__main__":
    sys.exit(main())
