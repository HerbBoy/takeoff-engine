import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const cwd = "/opt/opentakeoff";
const localToken = randomBytes(32).toString("hex");
const traceRun = process.argv.includes("--trace-run");
const idleSeconds = process.argv.includes("--quick") ? 0 : 121;
const base = mkdtempSync(join(tmpdir(), "takeoff-proof-"));
const transport = new StdioClientTransport({
  command: traceRun ? "python" : join(cwd, "headless/entrypoint.sh"),
  args: traceRun ? ["headless/run.py", "stdio"] : ["stdio"],
  cwd,
  env: { OTP_LOCAL_TOKEN: localToken, OPENBLAS_NUM_THREADS: "1", OMP_NUM_THREADS: "1" },
  stderr: "inherit",
});
const client = new Client({ name: "offline-proof", version: "1" });
const call = async (name, args = {}) => {
  const reply = await client.callTool({ name, arguments: args }, undefined, { timeout: 120_000 });
  const text = reply.content.find((item) => item.type === "text")?.text;
  assert.ok(!reply.isError, `${name}: ${text}`);
  return { reply, data: text && JSON.parse(text) };
};
const person = async (path, method = "GET", body) => {
  const response = await fetch("http://127.0.0.1:8765" + path, {
    method, headers: { "X-OTP-Local-Token": localToken, "Content-Type": "application/json" },
    body: JSON.stringify(body), redirect: "error",
  });
  return { status: response.status, data: await response.json() };
};

try {
  await client.connect(transport, { timeout: 120_000 });
  const status = (await call("connection_status")).data;
  assert.equal(status.app.connected, true);
  assert.equal(status.kentucky_ai.connected, false);
  const tools = (await client.listTools()).tools;
  assert.ok(!tools.some((t) => t.name === "list_kentucky_tools"));
  console.log("PASS FastAPI startup and MCP stdio handshake");
  const before = performance.now();
  await sleep(idleSeconds * 1000);
  assert.ok(performance.now() - before >= idleSeconds * 1000);
  console.log(`PASS idle ${Math.floor((performance.now() - before) / 1000)} s`);

  const refusal = await client.callTool({ name: "list_kentucky_tools", arguments: { refresh: true } });
  assert.equal(refusal.isError, true);
  assert.match(refusal.content[0].text, /disabled in the offline headless fork/);
  const market = await person("/api/marketplace");
  assert.equal(market.status, 403);
  assert.match(market.data.detail, /Plan Indexer are disabled/);
  console.log("PASS explicit hosted-service and Marketplace refusal");

  const sheet = "sample-plan.pdf";
  const plan = (await call("load_plan", { path: join(cwd, "proof", sheet) })).data;
  assert.equal(plan.page_count, 1);
  const project = plan.project_id;
  const index = await person(`/api/projects/${project}/plan-index/rebuild`, "POST");
  assert.equal(index.status, 402, JSON.stringify(index.data));
  assert.match(index.data.detail.message, /Plan Indexer are disabled/);
  const hosted = await person(`/api/projects/${project}/canvas/more-doors?sheet=${sheet}`, "POST");
  assert.equal(hosted.status, 402, JSON.stringify(hosted.data));
  assert.match(hosted.data.detail.message, /hosted services.*disabled/);
  console.log("PASS Plan Indexer and hosted door model refusals");
  const image = (await client.readResource({
    uri: `takeoff://project/${project}/sheet/${sheet}/image`,
  })).contents[0];
  assert.equal(image.mimeType, "image/png");
  const png = Buffer.from(image.blob, "base64");
  assert.equal(png.subarray(0, 8).toString("hex"), "89504e470d0a1a0a");
  console.log(`PASS PDF import and PNG render ${png.readUInt32BE(16)}x${png.readUInt32BE(20)}`);

  for (const stage of ["measure", "revise", "handoff"]) await call("open_tool_stage", { stage });
  const scale = await person(`/api/projects/${project}/canvas/confirm-scale`, "POST",
    { sheet_id: sheet, label: "1/4\" = 1'-0\"" });
  assert.equal(scale.status, 200, JSON.stringify(scale.data));
  const verts = [[243, 1361], [1217, 1361], [1217, 787], [243, 787]];
  const polygon = (await call("measure_polygon", { sheet, verts, condition: "LVT-1" })).data;
  const area = polygon.area_sf;
  assert.ok(Math.abs(area - 431.39) < 0.01, JSON.stringify({ area }));
  const line = (await call("measure_line", { sheet, pts: [[243, 1361], [1217, 1361]], condition: "WB-1" })).data;
  const length = line.length_lf;
  assert.ok(Math.abs(length - 27.0556) < 0.01, JSON.stringify({ length }));
  const markers = (await call("place_count", { sheet, points: [[700, 1000], [1700, 1000]], condition: "FD-1" })).data;
  const count = markers.ea_total;
  assert.equal(count, 2);
  console.log(`PASS scale and quantity tools, ${area} SF, ${length} LF, ${count} EA`);

  const ids = [polygon.shape_id, line.shape_id, ...markers.shape_ids];
  assert.equal(new Set(ids).size, 4);
  assert.ok(ids.every(Boolean));
  const review = (await call("propose_shape_review", {
    project_id: project, op: "keep", shape_ids: ids, reason: "offline proof",
  })).data;
  assert.equal(review.state, "awaiting_approval");
  const decision = await person(
    `/api/projects/${project}/agent-approvals/${review.approval.approval_id}/decision`,
    "POST", { approve: true, execute: true },
  );
  assert.equal(decision.data.state, "committed", JSON.stringify(decision.data));
  const verified = (await call("verify_takeoff", { project_id: project, shape_ids: ids })).data;
  assert.equal(verified.pending_review, false);
  console.log("PASS local HTTP review and commit of four MCP marks");

  const dxf = join(base, "plan.dxf");
  await call("export_dxf", { project_id: project, sheet, path: dxf });
  const exported = readFileSync(dxf, "latin1");
  assert.match(exported, /SECTION/);
  assert.match(exported, /ENTITIES/);
  assert.match(exported, /LWPOLYLINE/);
  console.log(`PASS DXF export (${exported.length} bytes)`);
} finally {
  await client.close();
  rmSync(base, { recursive: true, force: true });
}
