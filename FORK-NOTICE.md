# OpenTakeoff offline headless fork

Forked from OpenTakeoff v1.0.15. The upstream copyright and AGPL-3.0-only license apply. See LICENSE, THIRD-PARTY-NOTICES.md and docs/licenses.

The fork disconnects the Tauri updater and its install ID. Headless mode disables install-ID telemetry, Kentucky AI account and Marketplace calls, hosted models, Plan Indexer access, remote background schedulers and first-use OCR downloads. MCP uses the local HTTP service and refuses redirects in headless mode. The upstream local measurement and export engines remain in use.

The Linux CPU image, stdio and HTTP launcher, proof harness, logs and recon report are additions to this fork.
