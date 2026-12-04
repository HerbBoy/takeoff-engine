# syntax=docker/dockerfile:1
# Base images are pinned by digest so a build from this commit is reproducible. To refresh:
#   docker buildx imagetools inspect node:24-bookworm-slim     (and python:3.12-slim-bookworm)
# then replace the sha256 below with the index "Digest:" and note the change in FORK-NOTICE.md.
# Debian packages (apt-get below) are not version-pinned; see FORK-NOTICE.md.
FROM node:24-bookworm-slim@sha256:f3690d9da7fcdea20facb2f14f08cbd0f6e442164d8b4bae44f11e850597b48f AS js-deps
ENV ONNXRUNTIME_NODE_INSTALL_CUDA=skip
WORKDIR /opt/opentakeoff
COPY frontend/package*.json frontend/
COPY mcp/package*.json mcp/
RUN npm ci --prefix frontend --omit=dev --ignore-scripts --no-audit --no-fund && \
    npm ci --prefix mcp --omit=dev --ignore-scripts --no-audit --no-fund && npm cache clean --force

# The npm tarball includes other OS/architecture binaries. Keep the Linux CPU build for this image.
RUN target_arch="$(node -p process.arch)" && \
    find frontend/node_modules/onnxruntime-node/bin/napi-v6/linux -mindepth 1 -maxdepth 1 \
        -type d ! -name "$target_arch" -exec rm -rf {} + && \
    rm -rf frontend/node_modules/onnxruntime-node/bin/napi-v6/darwin \
           frontend/node_modules/onnxruntime-node/bin/napi-v6/win32 \
           frontend/node_modules/@napi-rs/canvas-linux-*-musl

FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64 AS runtime
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 OTP_HEADLESS=1 \
    OPENTAKEOFF_NO_BROWSER=1 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
WORKDIR /opt/opentakeoff
COPY --from=js-deps /usr/local/bin/node /usr/local/bin/node
COPY desktop/requirements.lock /tmp/requirements.lock
RUN apt-get update && apt-get install -y --no-install-recommends \
        libglib2.0-0 libgl1 libgomp1 libpango-1.0-0 libpangoft2-1.0-0 \
        fonts-dejavu-core tini && rm -rf /var/lib/apt/lists/* && \
    pip install --no-cache-dir --only-binary=:all: --require-hashes -r /tmp/requirements.lock && \
    useradd --create-home --uid 10001 takeoff
COPY --from=js-deps /opt/opentakeoff/frontend/node_modules frontend/node_modules
COPY --from=js-deps /opt/opentakeoff/mcp/node_modules mcp/node_modules
COPY backend/ backend/
COPY frontend/src/ frontend/src/
COPY frontend/package.json frontend/package.json
COPY mcp/ mcp/
COPY LICENSE THIRD-PARTY-NOTICES.md FORK-NOTICE.md ./
COPY docs/licenses/ docs/licenses/
COPY headless/ headless/
USER takeoff
ENTRYPOINT ["/usr/bin/tini", "--", "/opt/opentakeoff/headless/entrypoint.sh"]
CMD ["stdio"]

FROM runtime AS proof
USER root
RUN apt-get update && apt-get install -y --no-install-recommends strace && rm -rf /var/lib/apt/lists/*
COPY proof/exercise.mjs mcp/headless-proof.mjs
COPY evals/mcp-workflow-bench/plan-set/control/sample-plan.pdf proof/sample-plan.pdf
USER takeoff

FROM runtime AS final
