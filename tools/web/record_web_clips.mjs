// Records real 1280x720 WebM gameplay clips directly from the live Godot WebGL canvas in Chrome.
// Usage: node tools/web/record_web_clips.mjs http://127.0.0.1:8765/index.html docs/demo_clips
import { mkdirSync, writeFileSync } from "node:fs";

const url = process.argv[2] ?? "http://127.0.0.1:8765/index.html";
const out = process.argv[3] ?? "docs/demo_clips";
mkdirSync(out, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const targets = await (await fetch(`http://127.0.0.1:${process.env.CDP_PORT || 9333}/json/list`)).json();
const page = targets.find((t) => t.type === "page");
if (!page?.webSocketDebuggerUrl) throw new Error("No Chrome target");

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
  const started = await evalJs(`(() => {
    const c = document.querySelector('canvas');
    const stream = c.captureStream(30);
    window.__chunks = [];
    const mime = MediaRecorder.isTypeSupported('video/webm;codecs=vp9') ? 'video/webm;codecs=vp9' : 'video/webm';
    window.__rec = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 3500000 });
    window.__rec.ondataavailable = (e) => { if (e.data && e.data.size > 0) window.__chunks.push(e.data); };
    window.__rec.start(250);
    return mime;
  })()`);
  if (!started) throw Error("MediaRecorder could not start");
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
  // WebM MediaRecorder emits VP8/VP9 video as SimpleBlocks inside streaming clusters.
  let pos = data.indexOf(Buffer.from("1f43b675", "hex"));
  if (pos < 0) throw Error("Missing WebM cluster");
  function vint() {
    const width = Math.clz32(data[pos]) - 23;
    if (width > 8 || pos + width > data.length) throw Error("Invalid WebM size");
    let value = data[pos++] & (255 >> width);
    for (let i = 1; i < width; i++) value = value * 256 + data[pos++];
    return value;
  }
  let base = 0, last = 0, frames = 0, gap = 0;
  while (pos < data.length) {
    if (data.subarray(pos, pos+4).toString("hex") === "1f43b675") {
      pos += 4; vint(); continue;
    }
    const tag = data[pos++], size = vint();
    if (pos + size > data.length) throw Error("Truncated WebM");
    if (tag === 0xe7) base = data.readUIntBE(pos, size);
    if (tag === 0xa3) {
      const time = base + data.readInt16BE(pos+1);
      gap = Math.max(gap, time-last);
      last = time; frames++;
    }
    pos += size;
  }
  console.log({filename, frames, milliseconds:last, maxGap:gap});
  const minimum = filename.includes("arcade_demo") ? 89000 : 3000;
  if (last < minimum || frames < minimum/100 || gap > 2000 || exceptions.length)
    throw Error("Incomplete recording, original file preserved");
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
await startRec();
// Simultaneous 1P (D + J) and 2P (ArrowRight + Enter) movement & fire!
await keyDown("KeyD", "d", 68);
await keyDown("KeyJ", "j", 74);
await keyDown("ArrowRight", "ArrowRight", 39);
await keyDown("Enter", "Enter", 13);
await sleep(1200);
await tap("Space", " ", 32, 320);
await tap("ControlRight", "Control", 17, 320);
await sleep(3000);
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

// Reload only after co-op. Never capture a canvas from the preceding document.
if (!demoOnly) {
  await send("Page.reload");
}
await waitFor("MainMenu for Demo", s => s.scene === "MainMenu", 35000);
await click(40, 40);
await startRec();
await click(640, 360);
await waitFor("ArcadeDemo", s => s.scene === "ArcadeDemo" && !s.demoAttract, 15000);
const start = Date.now();
await waitFor("controls", s => s.controlsEnabled, 15000);
await keyDown("KeyJ", "j", 74);
let bomb = 0, moving = false, firing = true, jumped = false;
const shots = [31500, 35000, 40000, 53500, 57500];
while (true) {
  const s = await evalJs("window.__skyline");
  const elapsed = Date.now() - start;
  if (s?.scene === "MainMenu" && !s.demoActive) break;
  if (elapsed > 160000) throw Error("Demo did not return to menu");
  if (elapsed >= shots[bomb]) { await tap("KeyQ", "q", 81); bomb++; }
  if (elapsed > 7500 && !jumped) {
    await tap("Space", " ", 32, 320);
    jumped = true;
  }
  // Leave time for the mech to telegraph and fire before the rail cannon kills it.
  const shoot = elapsed < 74000 || elapsed > 84300;
  if (shoot !== firing) {
    await (shoot ? keyDown : keyUp)("KeyJ", "j", 74);
    firing = shoot;
  }
  const move = elapsed < 44000 && elapsed % 4000 < 900;
  if (move !== moving) {
    await (move ? keyDown : keyUp)("KeyD", "d", 68);
    moving = move;
  }
  await sleep(150);
}
await keyUp("KeyJ", "j", 74);
await stopRecAndSave("v12_web_arcade_demo.webm");
ws.close();
