# OpenTakeoff v1.0.15 offline headless fork

Base `e2b55754b668b7a561a8aa867b97d36c1362a3f9` on branch `headless`. Work was confined to the new local clone. The upstream license, notices and copyright headers are retained. The scope comes from issue #710, the sidecar decision in #600 and the later benchmark in #599.

## Egress map

Line numbers in this table refer to **upstream v1.0.15**. The map covers production application paths, separate browser/desktop paths and dependency acquisition. Development evaluations, CI and release builders can have their own network clients.

| Upstream path | Destination or transport | Trigger | Headless disposition |
| --- | --- | --- | --- |
| `desktop/src-tauri/src/updates.rs:49–116`, `desktop/src-tauri/src/shell.rs:1124–1133,1157–1225` | Kentucky AI update manifests, GitHub Releases stable/beta JSON and signed artefacts | Launch, periodic timer or Check for updates menu | Removed updater plugin registration, timers, menu, banner and download/apply hooks. Desktop is absent from image. |
| `desktop/src-tauri/src/shell.rs:191–202,1170–1193`, `desktop/src-tauri/src/paths.rs:75–106`, `backend/desktop_usage_api.py:31–33,75–86` | UUID in desktop settings and `X-OT-Install` on Kentucky AI update requests | First desktop launch, updates, usage setting | Desktop no longer invokes ID creation or passes its settings into the backend. Headless usage API has no settings path. |
| `backend/app_events.py:42–64,95–133,140–183,215–221`, `backend/main.py:576–581` | Kentucky AI `/api/ka/v1/app/events` with install ID and possible account token | First launch, queued product event and flush | Headless has no ID or queue path, even if a desktop settings path is supplied. |
| `frontend/src/pages/Marketplace.jsx:130–138`, `backend/ka_account_api.py:383–478`, `backend/kentucky_link.py:57–69,88–126,144–207` | Browser polls local account and shelf endpoints. Backend uses Kentucky AI account, billing, stacks, models and extensions | Marketplace open, account changes, explicit refresh and cached entitlement expiry | No browser build; headless account/marketplace router refuses with 403, no platform credentials returned. |
| `backend/ka_account.py:251–273`, `backend/ka_account_api.py:169–230,256–357`, `desktop/src-tauri/src/portal.rs:22,250–288` | Kentucky AI OAuth, profile, portal and billing; portal can include Google, Microsoft and Stripe | Sign-in, refresh, status, Portal open/probe and billing | Account routes and backend account HTTP disabled, Tauri and browser omitted. |
| `mcp/app/server.js:131–155,194–204,235–275`, `mcp/app/kentucky.js:71–74,142–176,193–242,300–347` | Kentucky AI tool catalogue and prediction endpoints, either direct or forwarded through local FastAPI; OAuth discovery and token exchange | MCP tools/list, refresh and tool calls, account status/sign-in and 300 s catalogue timer | Skip catalogue and timer in headless and refuse hosted calls. Local discovery accepts a literal IPv4 loopback endpoint and refuses redirects. |
| `backend/agent_core/catalogue.py:123–145`, `backend/mcp_api.py:618–693` | Kentucky AI catalogue and dynamic model/tool calls behind authenticated app MCP bridge | Explicit catalogue, quote or tool call | Catalogue credential source returns empty before any account refresh. Headless MCP makes no calls to the bridge. |
| `backend/kentucky_ai.py:260–280,361–375`, `backend/plan_models.py:113,626–634`, `backend/door_detect.py:175–188`, `docs/PLAN_MODELS.md:43–55` | Kentucky AI hosted model prediction and chat routes; rendered input can include a plan or its crop | Window/wall models, Find more doors, hosted assistant and other paid inference | Central request and stream gates refuse even with gate=False. Explicit model run, more-doors and agent find-doors API requests refuse before inference. The drawn-door reader at `backend/main.py:6468` is a separate local vector path. |
| `backend/floor_model.py:55–61,94–129`, `backend/views_vlm.py:34–62`, `backend/coverage_lookup.py:260–281`, `backend/claude.py:66–78,159–212` | Kentucky AI floor/vision model probes and inference, tenant AI gateway/manufacturer lookup | Optional probes or inference/lookup requests | Hosted feature and credential gates are closed. Local geometry stays available. |
| `backend/plan_indexer_client.py:378–395,650–703,857–872,972–1000,1025–1049`, `backend/plan_reading.py:62–90`, `backend/main.py:6322–6375` | Kentucky AI Plan Indexer job creation/uploads, polling, result, refresh and cancel | Upload/index worker, record refresh, explicit rebuild/re-read/stop, spec indexing | Upstream reader authorization refuses in headless even if a grant env is present. The shared hosted request gate and explicit index mutation routes refuse. Source metadata and free local readers are separate. |
| `backend/os_models/__init__.py:38–49,116–153`, `backend/os_ocr.py:28–45,71–108` | Pinned PaddlePaddle ONNX weights on Hugging Face | First browser or backend local OCR use on a cache miss | Headless requires staged files and raises a missing-weight error without downloading. No startup OCR download. |
| `backend/sam_room.py:40–60`, `mcp/scripts/os_read_cli.mjs:54–59` | Local SAM2 weights and local PDF.js fonts/CMaps | SAM2 opt-in, PDF text/vector read | SAM2 needs explicitly installed models and is off in the container. PDF.js assets come from the installed package. |
| `frontend/src/styles/fonts.css:1–12`, `frontend/index.html`, `frontend/src/lib/cloud/googleAuth.js:18–19,245`, `frontend/src/lib/cloud/drive.js:13–14,59–162`, `frontend/src/lib/cloud/graphDrive.js:43,97`, `frontend/src/lib/cloud/msalAuth.js:31`, `frontend/src/components/RfiEmailDialog.jsx:28–29` | Same-origin WOFF2 fonts, optional Google sign-in script and Google Drive/UserInfo, Microsoft OAuth/Graph and email-compose links | Browser loads theme; optional cloud login/sync/compose | Fonts are already local. The image contains source needed for Node engines, without browser assets or a webview. |
| `backend/main.py:551–558,639–651,814–821`, `backend/cloud_backup.py:256–277,438–469,501,577`, `backend/teams_sync.py:33,680–695`, `backend/teams_api.py:411–419` | Kentucky AI Cloud Backup upload/download and Teams HTTP/WebSocket relay | Timers or Teams reconnect; cloud actions | Remote schedules skipped and hosted/credential gates closed. |
| `backend/mailboxes/http.py:21–22`, `backend/mailboxes/gmail.py:14,27,139`, `backend/mailboxes/outlook.py:17,29,105–127`, `backend/mailboxes/oauth.py:92–98,158,234–235`, `backend/inbox_actions.py:455,485`, `backend/notify.py:76` | Gmail/Graph OAuth and mail APIs, external attachment and bid links, DNS, SMTP | Connected inbox collector, explicit mailbox action, mail job on a configured hosted service | Collector skipped. No provider credentials are passed at launch. Other explicit integrations remain fenced by the network namespace. |
| `backend/geocode.py:16,40`, `backend/pricing.py:265`, `backend/db.py:32–44`, `backend/workspace_export.py:357` | Google Maps, operator-selected URL, optional hosted Postgres | Route/distance, supplier pricing or collaboration/replica mode | Local files mode, with deployment credentials and URLs excluded from the launcher. Namespace fences remaining outbound-capable routes. |
| `backend/gpt.py:89`, `backend/gemini.py:88`, `backend/agent_runtime/cerebras_provider.py:283`, `backend/agent_runtime/openrouter_provider.py:416`, `backend/agent_eval/gateway.py:37–41,117` | Legacy/direct SDK endpoints and standalone evaluation providers | When explicitly wired or used by dev/eval code | Launcher passes no provider keys or external configuration. Production feature calls go through offline gates. |
| `backend/mcp_api.py:175–204`, `mcp/scripts/build-package.mjs:45`, `desktop/scripts/assemble-resources.sh:84,156,198,243`, `desktop/requirements.lock`, `frontend/package-lock.json`, `mcp/package-lock.json` | npm registry, PyPI, GitHub/desktop artefacts and tool installers | Image/bundle dependency installation, or user invokes upstream npx instructions | Installs occur at Docker build time. Headless does not offer npx instructions and launches the copied Node binary with installed modules. No pip/npm command is invoked at runtime. |
| `backend/pdfdoc.py:3129–3143` | WeasyPrint asset loader | Rendering export HTML as PDF | Upstream permits only inline data URIs. No remote export asset fetch is available through this loader. |
| `backend/local_server.py:150–180`, `backend/mcp_api.py:161–171,308–324`, `mcp/app/discovery.js:62–87`, `mcp/app/client.js:66–78` | FastAPI loopback and workspace-local discovery; upstream also accepts an arbitrary explicit URL and auto-opens the browser on a TTY | Startup, client connection and every MCP operation | Literal `127.0.0.1` only in the headless launcher with a per-job agent token, no browser startup and no redirects. |

System/library activity, including DNS, is covered dynamically by the native syscall trace. The static map groups wrappers around shared transports. It does not establish reachability for every input through every retained route.

## Entry points and usage

Upstream `backend/local_server.py:136–208` sets local mode, locks the workspace and starts one Uvicorn worker on loopback. `backend/mcp_api.py:308–324` issues a personal agent token using the local-seat token. `mcp/index.js:5–8` sets up MCP stdio, and `mcp/app/client.js:66–78` proxies through authenticated local HTTP. The fork launcher does the seat-to-agent bootstrap and keeps FastAPI logs on stderr. It creates an ephemeral workspace and account home for each start unless a separate job workspace is explicitly provided with `SPLINE_WORKSPACE`. Preserve the job directory only as needed for inputs and outputs.

```sh
docker build --platform linux/amd64 -t takeoff-fork-wip .
docker run --rm -i --network none --cap-drop ALL --memory 1536m takeoff-fork-wip
```

Invoke the first command during image preparation. Supply MCP JSON-RPC on stdin with no TTY. In HTTP mode supply a fresh `OTP_LOCAL_TOKEN` through the container environment and use `takeoff-fork-wip http`. The caller must share the network namespace (such as `docker exec`); FastAPI only listens on 127.0.0.1:8765. The local seat uses `X-OTP-Local-Token`; agent integrations can call `POST /api/mcp/connect` as the seat and then use the returned token under `X-Spline-Agent-Token` with the official connector header. Use a job-specific input/output mount when file paths must outlive the container.

## Commits

- `025f5755` Disconnect the desktop updater and install ID wiring.
- `0cfabc39` Disable hosted features, marketplace and model downloads in headless mode.
- `42ebc03f` Package the offline Linux CPU sidecar with stdio and loopback HTTP.
- `88f01990` Exercise the takeoff workflow with denied and traced networking.
- `8d8e684b` Refuse direct hosted-tool bridge calls in offline mode.
- `778c413a` Support down tunnel devices and trim foreign native binaries.
- `84175582` Verify the review gate before exporting accepted geometry.
- The report and recorded results are in the following documentation commit.

## Proof

The shipped fixture is the synthetic 891-byte `evals/mcp-workflow-bench/plan-set/control/sample-plan.pdf` (`8bddc98ecd11f4dde7b6e3c606fbc45eda18bb7319b5413a9102b2f984f35c14`). Only the synthetic fixture was used.

```sh
./proof/run-proof.sh
```

The script builds with `docker build --platform linux/amd64 --target proof --progress plain -t takeoff-fork-wip:proof .`. Its Docker runs use 2 CPUs and 1536 MiB of RAM. The denied run uses `--network none`. The observed run creates a fresh Docker `--internal` bridge and records `strace -f -tt -s 0 -yy -e trace=%network -o /tmp/network.trace node mcp/headless-proof.mjs --trace-run`. The harness invokes the same Python launcher in both, with only the topology check bypassed for the bridge run. The Docker and strace arguments and cleanup are in the script.

Implementation tested at `8417558297885eb4b7a55c0c9604f4dca5b03190`. The Linux/AMD64 proof image is `sha256:886bfe1b9449d45d9491320e10366a21acb3387af3afe560a157903a38643d4b` (2,475,383,094 bytes according to Docker). Both runs use the same image.

| Check | `--network none` | Recorded internal bridge |
| --- | --- | --- |
| FastAPI startup, MCP handshake, tool listing and idle | Pass, 121 s idle | Pass, 121 s idle |
| Explicit Marketplace, Plan Indexer and hosted door model requests | Pass, 403 / 402 / 402 | Pass, 403 / 402 / 402 |
| PDF page rendered to PNG | Pass, 1400 × 906 | Pass, 1400 × 906 |
| Scale, area, length and counts | Pass, 431.39 SF, 27.06 LF, 2 EA | Pass, 431.39 SF, 27.06 LF, 2 EA |
| HTTP review, verified shapes and DXF export | Pass, four committed marks, 3829-byte DXF | Pass, four committed marks, 3829-byte DXF |
| Non-app IPv4 or IPv6 destination calls | Network namespace denied egress | 0 non-app calls and 125 loopback HTTP destination calls |

See [exact commands](proof/commands.log), [denied run](proof/none.log), [observed run](proof/recorded.log), [syscalls](proof/recorded.strace) and [destination count](proof/destinations.log).

The production target also built as `sha256:4d922a123341cb3d3992e21486bf481afdefd86bea13415b753c9e77cc4021d2` (2,471,564,323 bytes). Its default entrypoint in `http` mode served an authenticated empty project list on loopback under `--network none` and refused a normal bridge. See the [release build](proof/release-build.log) and [HTTP smoke commands and output](proof/http-mode.log).

## Issues found during dry runs

- Docker Desktop's Linux kernel adds down tunnel devices even when `--network none` is set. The startup guard checks active interfaces with Linux interface flags so those devices do not prevent startup.
- Exporting immediately after agent measurement returns 409. The DXF path exports reviewed shapes, and MCP writes start as pencil proposals. The proof sends the human approval over authenticated local HTTP before requesting the export.
- The first dependency build and a smoke test competed for disk I/O on the Intel Mac. The reproducible proof builds first, then runs one limited container at a time.

## Open risks and limits

- Quantity verification can log an upstream “sheet numbers unavailable” traceback when it consults the gated index (`backend/main.py:11908`, `backend/plan_index.py:394`, fork lines). The helper continues with sheet keys, the explicit paid routes still refuse, and the proof verifies and exports the measured marks. It remains a diagnostic-noise issue.

- The default Linux entrypoint refuses a namespace with an active non-loopback interface. Docker `--network none` is the deployment boundary. Container-local HTTP works within that namespace. A standard Kubernetes pod with an Ethernet interface cannot start via this entrypoint. A deployment that shares a CRM pod network namespace needs a separately tested egress policy and startup design.
- Drawn vector doors use the local reader. The hosted detector from this tag is intentionally unavailable. OCR downloads are off and the image omits weights. A mounted pinned `OTP_OCR_MODEL_DIR` can supply backend OCR weights. Raster OCR, private SAM2 weights, native CAD conversion, plan-set sizes and benchmarking are outside this proof.
- Third-party integrations remain in upstream source. Kernel isolation covers those routes and dependency behavior. Do not mount host sockets, proxy sockets, the Docker socket, production accounts or shared tenant data. Each run needs an isolated filesystem and namespace, even if reusing the image.
- Only the npm and Python dependency graphs are lockfile-pinned. Image base tags and Debian package revisions can change on rebuild. A distribution release still needs supply-chain review, exact corresponding source and a counsel review of the AGPL boundary described in #600.
- This exercise checks synthetic geometry, tool wiring and egress for the covered workflow. Issue #599 remains a separate blind accuracy benchmark.

## Five-line verdict

- OpenTakeoff v1.0.15 runs headless on Linux/AMD64 with MCP over stdio and FastAPI on loopback.
- The `--network none` run passed startup, 121 seconds idle, PDF rendering, measurement, count, review and DXF export.
- The traced bridge run passed the same workflow with zero non-app IP destination calls.
- Hosted models, Marketplace and Plan Indexer fail closed, and the upstream AGPL notices are preserved.
- Deployment requires an isolated namespace. The sheet-number warning and Kubernetes deployment constraint remain documented above.
