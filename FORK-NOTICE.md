# OpenTakeoff offline headless fork

Forked from OpenTakeoff v1.0.15. The upstream copyright and AGPL-3.0-only license apply. See LICENSE, THIRD-PARTY-NOTICES.md and docs/licenses.

The fork disconnects the Tauri updater and its install ID. Headless mode disables install-ID telemetry, Kentucky AI account and Marketplace calls, hosted models, Plan Indexer access, remote background schedulers and first-use OCR downloads. MCP uses the local HTTP service and refuses redirects in headless mode. The upstream local measurement and export engines remain in use.

The Linux CPU image, stdio and HTTP launcher, proof harness, logs and recon report are additions to this fork.

## Changes, 2026-12-04 (fork hygiene)

- README.md is replaced by a short fork README. Upstream's README, with its download, account and marketplace
  links, is in upstream's repository and in this repository's history at tag `v1.0.15`.
- `.github/` is removed: upstream CI, release, desktop, MCP publish, nightly and CLA workflows, Dependabot,
  CODEOWNERS, FUNDING and the issue and PR templates. The fork has no CI. `glama.json`, which listed Kentucky AI as
  maintainer of this MCP server, is removed.
- Headless startup and fail-closed messages call this software "takeoff-engine (fork of OpenTakeoff)" instead of
  presenting it as OpenTakeoff (`headless/entrypoint.sh`, `headless/run.py`, `backend/kentucky_ai.py`,
  `backend/ka_account.py`, `mcp/app/server.js`). `proof/exercise.mjs` matches the new refusal text. The recorded
  logs in `proof/` predate this change and still show the old text.
- The Dockerfile pins both base images by digest: `node:24-bookworm-slim@sha256:f3690d9d…` and
  `python:3.12-slim-bookworm@sha256:44cf1793…`. These are the digests the recorded proof build pulled. To refresh,
  run `docker buildx imagetools inspect <tag>`, copy the index digest into the Dockerfile, and record it here.
  Debian packages installed with `apt-get` are still not version-pinned. npm and Python dependencies are
  pinned by lockfiles.
- Not renamed, on purpose: internal identifiers and brand constants (`APP_NAME = "OpenTakeoff"` in
  `backend/config.py`, `/opt/opentakeoff`, `OPENTAKEOFF_*` and `OTP_*` environment variables, `app: "opentakeoff"`
  in the hello handshake, package names, User-Agent strings, the `opentakeoff-job-` temp prefix). They are not
  presented to end users of the headless path, and renaming them would make the fork diverge from upstream for no
  user-facing benefit. Upstream code paths that only run outside headless mode (desktop, browser UI, Kentucky AI
  account routes, which return 403 in headless) keep upstream wording. LICENSE, THIRD-PARTY-NOTICES.md,
  `docs/licenses/`, CLA.md, copyright headers and other upstream documentation are unchanged.

## AGPL section 7 additional terms (finding)

THIRD-PARTY-NOTICES.md says some ported code is distributed "with the section 7 additional terms in that
repository's NOTICE", meaning upstream commit `7e3986b`. That commit (2026-11-18) is in this repository's object
store but is not an ancestor of `v1.0.15`; it belongs to upstream's other source tree (`web/`, `server/`,
`engine/`). Its `NOTICE` contains an additional term under section 7(b), applying to material Kentucky AI authored
and contributions it distributes under the CLA:

> If you convey a modified version, or let users interact with one over a network, you must preserve the author
> attribution "OpenTakeoff, an open project by Kentucky AI (https://opentakeoff.kentucky-ai.com)" in the
> Appropriate Legal Notices the program displays (the license line on the plan-set home screen), and keep this
> NOTICE file with the source.

It also asks, as a request and not a license condition, that generated estimates, proposals, reports and marked sets keep
the line "Prepared with OpenTakeoff · opentakeoff.kentucky-ai.com".

The `v1.0.15` tree has no copy of that NOTICE. `docs/licenses/opentakeoff-NOTICE.txt` and
`backend/reading/NOTICE` hold only the copyright line, and the attribution string appears nowhere in the `v1.0.15`
source. To be safe, this fork adds a verbatim copy of the `7e3986b` NOTICE as
`docs/licenses/opentakeoff-7e3986b-NOTICE.txt`, which is copied into the image. The README carries the
attribution string. The headless engine displays no Appropriate Legal Notices of its own. Whether a product that
shows this engine's results must display the attribution is a question for counsel. No license text was changed.
