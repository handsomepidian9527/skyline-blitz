// Web build smoke test: serves nothing itself; expects the build at URL.
// Launch Chrome with --remote-debugging-port=9333, then: node tools/web/smoke_test.mjs <url> <outdir>
import { writeFileSync } from "node:fs";
const url = process.argv[2] ?? "http://localhost:8765/index.html";
const out = process.argv[3] ?? "/tmp";
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const targets = await (await fetch("http://127.0.0.1:9333/json/list")).json();
const page = targets.find((t) => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let id = 0;
const pending = new Map();
const logs = [];
ws.addEventListener("message", (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  if (m.method === "Runtime.consoleAPICalled") logs.push(`[${m.params.type}] ` + m.params.args.map((a) => a.value ?? a.description).join(" "));
  if (m.method === "Runtime.exceptionThrown") logs.push("[exception] " + m.params.exceptionDetails.text);
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const shot = async (name) => {
  const r = await send("Page.captureScreenshot", { format: "png" });
  writeFileSync(`${out}/${name}.png`, Buffer.from(r.result.data, "base64"));
};
const key = async (code, keyName, vk) => {
  for (const type of ["keyDown", "keyUp"]) {
    await send("Input.dispatchKeyEvent", { type, code, key: keyName, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
    await sleep(80);
  }
};
const evalJs = async (expr) => (await send("Runtime.evaluate", { expression: expr, returnByValue: true })).result.result.value;

await send("Runtime.enable");
await send("Page.enable");
await send("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
// Record every AudioContext the engine creates so we can read its state (suspended/running).
await send("Page.addScriptToEvaluateOnNewDocument", { source: `
  window.__ctxs = [];
  const Orig = window.AudioContext;
  window.AudioContext = class extends Orig { constructor(...a) { super(...a); window.__ctxs.push(this); } };
` });
await send("Page.navigate", { url });
await sleep(20000);
await shot("web_menu");
const audioBefore = await evalJs("(()=>{try{return [...(window.__ctxs||[])].map(c=>c.state)}catch(e){return 'n/a'}})()");
await send("Input.dispatchMouseEvent", { type: "mousePressed", x: 640, y: 360, button: "left", clickCount: 1 });
await send("Input.dispatchMouseEvent", { type: "mouseReleased", x: 640, y: 360, button: "left", clickCount: 1 });
await sleep(1500);
await shot("web_char_select");
await key("KeyD", "d", 68);
await sleep(400);
await key("Enter", "Enter", 13);
await sleep(4000);
await shot("web_level");
await key("KeyQ", "q", 81);           // BREAK bomb
await sleep(900);
await shot("web_break_bomb");
await key("KeyK", "k", 75);           // pause
await sleep(500);
await shot("web_pause");
await key("KeyK", "k", 75);           // resume
await sleep(500);
const audioAfter = await evalJs("(()=>{try{return [...(window.__ctxs||[])].map(c=>c.state)}catch(e){return 'n/a'}})()");
console.log(JSON.stringify({ audioBefore, audioAfter, logs }, null, 1));
ws.close();
process.exit(0);
