# takeoff-engine

A headless, no-egress fork of [OpenTakeoff](https://github.com/Kentucky-ai/opentakeoff) **v1.0.15** by Kentucky AI,
licensed **AGPL-3.0-only** (see [LICENSE](LICENSE)).

It runs the upstream plan-measurement ("takeoff") engine inside a Linux container with no network access. Callers
drive it over MCP (JSON-RPC on stdio) or over authenticated HTTP on loopback. There is no browser UI and no desktop
app.

**Not affiliated with or endorsed by Kentucky AI.** "OpenTakeoff" names the upstream project this code comes from.
For the full product, downloads and support, go to the [upstream repository](https://github.com/Kentucky-ai/opentakeoff).

## Credit

OpenTakeoff, an open project by Kentucky AI (https://opentakeoff.kentucky-ai.com).
Copyright 2026 Kentucky AI and the OpenTakeoff contributors. The measurement, review and export engines are
upstream's. Third-party components keep their own licenses: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) and
[docs/licenses/](docs/licenses/).

## What this fork changes

[FORK-NOTICE.md](FORK-NOTICE.md) lists every change. In short:

- The desktop auto-updater and install-ID telemetry are disconnected.
- In headless mode, Kentucky AI hosted services are **unavailable**: hosted models, the Marketplace, account
  sign-in, **Plan Indexer**, cloud backup and first-use model downloads. Their routes and MCP tools refuse with
  HTTP 403/402 instead of calling out.
- A Linux CPU container image, a stdio/HTTP launcher and an egress proof harness are added.
- Upstream CI, release and publish workflows are removed.

[RECON-REPORT.md](RECON-REPORT.md) maps every upstream network path and how headless mode handles it.

## Build and run

```sh
docker build --platform linux/amd64 -t takeoff-engine .

# MCP over stdio (default): send JSON-RPC on stdin, no TTY
docker run --rm -i --network none --cap-drop ALL --memory 1536m takeoff-engine

# HTTP on 127.0.0.1:8765 inside the container's namespace; the caller supplies the seat token
docker run --rm --network none --cap-drop ALL -e OTP_LOCAL_TOKEN="$(openssl rand -hex 32)" takeoff-engine http
```

The entrypoint refuses to start if the container has an active non-loopback network interface, so
`--network none` is required. Each start gets a throwaway workspace unless `SPLINE_WORKSPACE` points at a job
directory. Usage details are in [RECON-REPORT.md](RECON-REPORT.md#entry-points-and-usage).

## Egress proof

[proof/run-proof.sh](proof/run-proof.sh) builds the proof image and runs a full takeoff (render, scale, measure,
review, DXF export) twice: once with `--network none`, once on an internal bridge under `strace`. The recorded run
made 0 non-loopback network calls. The logs are in [proof/](proof/), with results in
[RECON-REPORT.md](RECON-REPORT.md#proof).

## Source

This repository is the Corresponding Source for any build of it, including the [Dockerfile](Dockerfile) (base
images pinned by digest) and the [headless launcher](headless/).
