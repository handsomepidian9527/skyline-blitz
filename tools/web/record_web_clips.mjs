// Records real 1280x720 WebM gameplay clips directly from the live Godot WebGL canvas in Chrome.
// Usage: node tools/web/record_web_clips.mjs http://127.0.0.1:8765/index.html docs/demo_clips
import { mkdirSync, writeFileSync } from "node:fs";

const url = process.argv[2] ?? "http://127.0.0.1:8765/index.html";
const out = process.argv[3] ?? "docs/demo_clips";
mkdirSync(out, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const targets = await (await fetch("http://127.0.0.1:9333/json/list")).json();
const page = targets.find((t) => t.type === "page");
if (!page?.webSocketDebuggerUrl) throw new Error("No Chrome target on port 9333");

const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r, { once: true }));
let id = 0;
const pending = new Map();
const exceptions = [];
ws.addEventListener("message", (e) => {
  const m = JSON.parse(e.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  if (m.method === "Runtime.exceptionThrown") exceptions.push(m.params.exceptionDetails.text);
});
const send = (method, params = {}) =>
  new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const evalJs = async (expr, awaitPromise = false) => {
  const r = await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise });
  return r.result?.result?.value;
};
const click = async (x, y) => {
  await send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
  await sleep(60);
  await send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
  await sleep(100);
};
const keyDown = (code, keyName, vk) =>
  send("Input.dispatchKeyEvent", { type: "rawKeyDown", code, key: keyName, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
const keyUp = (code, keyName, vk) =>
  send("Input.dispatchKeyEvent", { type: "keyUp", code, key: keyName, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk });
const tap = async (code, keyName, vk, ms = 110) => { await keyDown(code, keyName, vk); await sleep(ms); await keyUp(code, keyName, vk); await sleep(90); };
const waitFor = async (label, pred, timeoutMs = 25000) => {
  const end = Date.now() + timeoutMs;
  while (Date.now() < end) {
    const s = await evalJs("window.__skyline || null");
    if (s && pred(s)) return s;
    await sleep(150);
  }
  throw new Error(`Timeout waiting for ${label}`);
};

const startRec = async () => {
  await evalJs(`(() => {
    const c = document.querySelector('canvas');
    const stream = c.captureStream(30);
    window.__chunks = [];
    const mime = MediaRecorder.isTypeSupported('video/webm;codecs=vp9') ? 'video/webm;codecs=vp9' : 'video/webm';
    window.__rec = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 3500000 });
    window.__rec.ondataavailable = (e) => { if (e.data && e.data.size > 0) window.__chunks.push(e.data); };
    window.__rec.start(250);
    return mime;
  })()`);
};

const stopRecAndSave = async (filename) => {
  const b64 = await evalJs(`new Promise((resolve) => {
    window.__rec.onstop = async () => {
      const blob = new Blob(window.__chunks, { type: 'video/webm' });
      const buf = await blob.arrayBuffer();
      const bytes = new Uint8Array(buf);
      let bin = '';
      for (let i = 0; i < bytes.length; i += 0x8000) bin += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
      resolve(btoa(bin));
    };
    window.__rec.stop();
  })`, true);
  const data = Buffer.from(b64, "base64");
  writeFileSync(`${out}/${filename}`, data);
  console.log(`SAVED ${out}/${filename} (${(data.length / 1024).toFixed(1)} KB)`);
};

await send("Runtime.enable");
await send("Page.enable");
await send("Page.bringToFront");
await send("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
await send("Page.navigate", { url });
await waitFor("MainMenu", (s) => s.scene === "MainMenu", 35000);
await evalJs("document.querySelector('canvas')?.focus()");
await sleep(300);

const demoOnly = process.argv.includes("--demo-only");

if (!demoOnly) {
// Clip 1: 2P CO-OP simultaneous movement + shooting + BREAK bomb + CRT toggle
await startRec();
await click(640, 304); // 2P CO-OP button (row 1: virtual y=140..164 -> 280..328)
await waitFor("CharSelect CO-OP", (s) => s.scene === "CharSelect" && s.mode === "coop", 10000);
await sleep(300);
await tap("Space", " ", 32); // P1 confirm
await sleep(250);
await tap("ArrowRight", "ArrowRight", 39); // P2 shift character
await sleep(250);
await tap("Enter", "Enter", 13); // P2 confirm
await waitFor("GameLevel CO-OP", (s) => s.scene === "GameLevel", 15000);
await waitFor("CO-OP controls ready", (s) => s.controlsEnabled && !s.introActive, 18000);
// Simultaneous 1P (D + J) and 2P (ArrowRight + Enter) movement & fire!
await keyDown("KeyD", "d", 68);
await keyDown("KeyJ", "j", 74);
await keyDown("ArrowRight", "ArrowRight", 39);
await keyDown("Enter", "Enter", 13);
await sleep(1600);
await keyUp("KeyD", "d", 68);
await keyUp("KeyJ", "j", 74);
await keyUp("ArrowRight", "ArrowRight", 39);
await keyUp("Enter", "Enter", 13);
await tap("KeyQ", "q", 81); // 1P BREAK bomb
await sleep(700);
await tap("F2", "F2", 113); // CRT ON
await sleep(700);
await tap("F2", "F2", 113); // CRT OFF
await sleep(300);
await stopRecAndSave("v12_web_coop_combat.webm");
}

// Clip 2: ARCADE DEMO (marked DEMO on-screen)
await send("Page.navigate", { url });
await waitFor("MainMenu for Demo", (s) => s.scene === "MainMenu", 35000);
await evalJs("document.querySelector('canvas')?.focus()");
await sleep(300);
await click(40, 40); // unlock audio / focus canvas
await sleep(200);
await startRec();
await click(640, 360); // ARCADE DEMO button (row 2: virtual y=168..192 -> 336..384)
await waitFor("ArcadeDemo", (s) => s.scene === "ArcadeDemo" || s.demoActive === true, 15000);
await sleep(6000); // capture drop-in + shooting with ARCADE DEMO banner
await evalJs("document.querySelector('canvas')?.focus()");
await tap("Escape", "Escape", 27, 160);
await sleep(800);
await stopRecAndSave("v12_web_arcade_demo.webm");

console.log(JSON.stringify({ ok: true, exceptions }, null, 2));
if (exceptions.length > 0) process.exit(1);
ws.close();
process.exit(0);
