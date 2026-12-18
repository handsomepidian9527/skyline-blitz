// Web build smoke test: serves nothing itself; expects the build at URL.
// Launch Chrome with --remote-debugging-port=9333, then:
//   node tools/web/smoke_test.mjs <url> <outdir>
import { mkdirSync, writeFileSync } from "node:fs";

const url = process.argv[2] ?? "http://127.0.0.1:8765/index.html";
const out = process.argv[3] ?? ".scratch/web-smoke";
mkdirSync(out, { recursive: true });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const assert = (cond, msg) => {
  if (!cond) throw new Error(`SMOKE FAIL: ${msg}`);
};

let ws;
const logs = [];
const exceptions = [];

try {
  const targets = await (await fetch(`http://127.0.0.1:${process.env.CDP_PORT || 9333}/json/list`)).json();
  const page = targets.find((t) => t.type === "page");
  assert(page && page.webSocketDebuggerUrl, "No Chrome page target");

  ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    ws.addEventListener("open", resolve, { once: true });
    ws.addEventListener("error", reject, { once: true });
  });

  let id = 0;
  const pending = new Map();
  ws.addEventListener("message", (e) => {
    const m = JSON.parse(e.data);
    if (m.id && pending.has(m.id)) {
      pending.get(m.id)(m);
      pending.delete(m.id);
    }
    if (m.method === "Runtime.consoleAPICalled") {
      const text = `[${m.params.type}] ` + m.params.args.map((a) => a.value ?? a.description).join(" ");
      logs.push(text);
    }
    if (m.method === "Runtime.exceptionThrown") {
      const detail = m.params.exceptionDetails;
      const text = `[exception] ${detail.text} ${detail.exception?.description ?? ""}`.trim();
      logs.push(text);
      exceptions.push(text);
    }
  });

  const send = (method, params = {}) =>
    new Promise((resolve) => {
      const i = ++id;
      pending.set(i, resolve);
      ws.send(JSON.stringify({ id: i, method, params }));
    });

  const shot = async (name) => {
    const r = await send("Page.captureScreenshot", { format: "png" });
    assert(r.result?.data, `Screenshot failed: ${name}`);
    writeFileSync(`${out}/${name}.png`, Buffer.from(r.result.data, "base64"));
  };

  const key = async (code, keyName, vk, holdMs = 110) => {
    await send("Input.dispatchKeyEvent", {
      type: "rawKeyDown",
      code,
      key: keyName,
      windowsVirtualKeyCode: vk,
      nativeVirtualKeyCode: vk,
    });
    await sleep(holdMs);
    await send("Input.dispatchKeyEvent", {
      type: "keyUp",
      code,
      key: keyName,
      windowsVirtualKeyCode: vk,
      nativeVirtualKeyCode: vk,
    });
    await sleep(100);
  };

  const click = async (x, y) => {
    await send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
    await sleep(60);
    await send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
    await sleep(100);
  };

  const evalJs = async (expr) => {
    const r = await send("Runtime.evaluate", { expression: expr, returnByValue: true });
    return r.result?.result?.value;
  };

  const getState = async () => await evalJs("window.__skyline || null");
  const getAudioStates = async () =>
    await evalJs("(() => { try { return [...(window.__ctxs || [])].map(c => c.state); } catch (e) { return []; } })()");

  const waitFor = async (label, predicate, timeoutMs = 20000, intervalMs = 150) => {
    const deadline = Date.now() + timeoutMs;
    let last = null;
    while (Date.now() < deadline) {
      last = await getState();
      if (last && predicate(last)) return last;
      await sleep(intervalMs);
    }
    throw new Error(`SMOKE TIMEOUT (${timeoutMs}ms) waiting for ${label}; last state=${JSON.stringify(last)}`);
  };

  await send("Runtime.enable");
  await send("Page.enable");
  await send("Emulation.setDeviceMetricsOverride", {
    width: 1280,
    height: 720,
    deviceScaleFactor: 1,
    mobile: false,
  });
  await send("Page.addScriptToEvaluateOnNewDocument", {
    source: `
      window.__ctxs = [];
      const Orig = window.AudioContext;
      if (Orig) {
        window.AudioContext = class extends Orig {
          constructor(...a) { super(...a); window.__ctxs.push(this); }
        };
      }
    `,
  });

  await send("Page.navigate", { url });

  // 1. Wait until MainMenu is live (no blind 20s sleep)
  await send("Page.bringToFront");
  const menuState = await waitFor("MainMenu", (s) => s.scene === "MainMenu", 35000);
  await evalJs("document.querySelector('canvas')?.focus()");
  await sleep(300);
  await shot("web_menu");
  const audioBefore = await getAudioStates();

  // Click blank space: unlocks audio, must NOT start a run
  await click(40, 40);
  await sleep(300);
  const afterBlank = await getState();
  assert(afterBlank?.scene === "MainMenu", `Blank click unexpectedly left MainMenu: ${afterBlank?.scene}`);

  // Click 1P SOLO button (virtual 320, 124 -> 640, 248 in 1280x720) -> CharSelect
  await sleep(400);
  await click(640, 248);
  await sleep(300);
  if ((await getState())?.scene === "MainMenu") {
    await key("Enter", "Enter", 13);
  }
  await waitFor("CharSelect", (s) => s.scene === "CharSelect", 10000);
  await sleep(250);
  await shot("web_char_select");

  // 2. Pick agent (Hyper Runner) and start mission
  await evalJs("document.querySelector('canvas')?.focus()");
  await key("KeyD", "d", 68);
  await sleep(300);
  await key("Space", " ", 32);
  await waitFor("GameLevel", (s) => s.scene === "GameLevel", 25000);

  // 3. Wait until intro parachute drop finishes and hero is actually controllable
  const readyState = await waitFor(
    "hero controls unlocked after intro drop",
    (s) => s.scene === "GameLevel" && s.controlsEnabled === true && s.introActive === false && s.bombs > 0,
    18000,
    120
  );
  await sleep(150);
  await shot("web_level");

  // 4. Throw BREAK bomb and assert bomb count actually decrements by 1
  const bombsBefore = readyState.bombs;
  await key("KeyQ", "q", 81, 100);
  const afterBombState = await waitFor(
    `bombs decremented from ${bombsBefore} to ${bombsBefore - 1}`,
    (s) => s.bombs === bombsBefore - 1,
    5000,
    80
  );
  await sleep(420); // let grenade detonate for explosion frame
  await shot("web_break_bomb");

  // 5. Pause and resume verification
  await key("KeyK", "k", 75);
  await waitFor("paused === true", (s) => s.paused === true, 5000, 80);
  await sleep(200);
  await shot("web_pause");
  await key("KeyK", "k", 75);
  const resumedState = await waitFor("paused === false", (s) => s.paused === false, 5000, 80);

  const audioAfter = await getAudioStates();
  const hasRunningAudio = Array.isArray(audioAfter) && audioAfter.includes("running");

  const summary = {
    ok: true,
    menuScene: menuState.scene,
    bombsBefore,
    bombsAfter: afterBombState.bombs,
    resumedPaused: resumedState.paused,
    audioBefore,
    audioAfter,
    exceptions,
    logCount: logs.length,
  };
  console.log(JSON.stringify(summary, null, 2));

  assert(exceptions.length === 0, `Page exceptions detected: ${exceptions.join("; ")}`);
  assert(hasRunningAudio, `AudioContext never reached running state: ${JSON.stringify(audioAfter)}`);
  assert(afterBombState.bombs === bombsBefore - 1, `Bomb count mismatch: ${bombsBefore} -> ${afterBombState.bombs}`);

  ws.close();
  process.exit(0);
} catch (err) {
  console.error(err?.stack || String(err));
  console.error(JSON.stringify({ exceptions, logs }, null, 2));
  if (ws && ws.readyState === WebSocket.OPEN) ws.close();
  process.exit(1);
}
