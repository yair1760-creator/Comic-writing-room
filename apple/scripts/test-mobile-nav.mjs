// Opening the look picker and then switching sections must work on a phone.
// A dim layer used to sit above the drawer, so a tap on a section closed the
// drawer instead of changing it.
import { createServer } from "node:http";
import { spawn } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const repoRoot = fileURLToPath(new URL("../..", import.meta.url));
const chromeBin = process.env.CHROME || "/usr/bin/google-chrome";
const types = {
  ".html": "text/html",
  ".css": "text/css",
  ".js": "text/javascript",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".ttf": "font/ttf",
  ".webmanifest": "application/manifest+json",
};

function fail(message) {
  console.error("FAIL", message);
  process.exitCode = 1;
}

const server = createServer((req, res) => {
  const url = new URL(req.url, "http://127.0.0.1");
  const path = normalize(join(repoRoot, decodeURIComponent(url.pathname)));
  if (!path.startsWith(repoRoot)) {
    res.writeHead(403);
    res.end();
    return;
  }
  try {
    const body = readFileSync(path);
    res.writeHead(200, { "content-type": types[extname(path)] || "application/octet-stream" });
    res.end(body);
  } catch (err) {
    res.writeHead(404);
    res.end();
  }
});

await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const port = server.address().port;
const profile = mkdtempSync(join(tmpdir(), "cwr-nav-"));
const chrome = spawn(chromeBin, [
  "--headless=new",
  "--disable-gpu",
  "--no-first-run",
  "--no-default-browser-check",
  "--remote-debugging-port=9344",
  `--user-data-dir=${profile}`,
  "about:blank",
], { stdio: "ignore" });

let browser;
try {
  const version = await waitForJson("http://127.0.0.1:9344/json/version");
  browser = new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    browser.onopen = resolve;
    browser.onerror = reject;
  });
  let nextId = 0;
  const pending = new Map();
  browser.onmessage = (event) => {
    const msg = JSON.parse(event.data);
    if (msg.id && pending.has(msg.id)) pending.get(msg.id)(msg);
  };
  function call(method, params = {}, sessionId) {
    const id = ++nextId;
    return new Promise((resolve, reject) => {
      pending.set(id, (msg) => msg.error ? reject(new Error(method + " " + JSON.stringify(msg.error))) : resolve(msg.result));
      const payload = { id, method, params };
      if (sessionId) payload.sessionId = sessionId;
      browser.send(JSON.stringify(payload));
    });
  }
  const { targetId } = await call("Target.createTarget", { url: "about:blank" });
  const { sessionId } = await call("Target.attachToTarget", { targetId, flatten: true });
  const send = (method, params) => call(method, params, sessionId);
  await send("Page.enable");
  await send("Runtime.enable");

  async function evalJs(expression) {
    const result = await send("Runtime.evaluate", { expression, awaitPromise: true, returnByValue: true });
    if (result.exceptionDetails) throw new Error(JSON.stringify(result.exceptionDetails.exception || result.exceptionDetails));
    return result.result.value;
  }
  const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
  async function tap(selector) {
    const box = await evalJs(`(() => {
      const el = document.querySelector(${JSON.stringify(selector)});
      if (!el) return null;
      const r = el.getBoundingClientRect();
      return { x: r.left + r.width / 2, y: r.top + r.height / 2 };
    })()`);
    if (!box) throw new Error("missing " + selector);
    const hit = await evalJs(`(() => {
      const el = document.elementFromPoint(${box.x}, ${box.y});
      if (!el) return "";
      const button = el.closest ? el.closest("button, a") : null;
      return (button && (button.id || button.getAttribute("data-section"))) || el.id || el.className || el.tagName;
    })()`);
    await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: box.x, y: box.y }] });
    await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
    await pause(250);
    return hit;
  }

  async function prepare(seed) {
    await send("Page.navigate", { url: `http://127.0.0.1:${port}/index.html` });
    await pause(600);
    await evalJs(`localStorage.clear();
      const seed = ${seed ? JSON.stringify(seed) : "null"};
      if (seed) {
        localStorage.setItem('comic-writing-room-v1', JSON.stringify(seed));
        localStorage.setItem('comic-writing-room-onboarding-seen', '1');
      }
      location.reload()`);
    await pause(900);
    if (!seed && !(await evalJs(`document.getElementById('onboarding').hidden`))) {
      await tap("#onboarding-skip");
    }
  }

  async function openAndCloseLook(fromSplash) {
    const opener = fromSplash ? "#splash-genre" : "#btn-genre";
    if (!fromSplash) await tap("#btn-more");
    const hit = await tap(opener);
    if (hit !== opener.slice(1)) fail(opener + " was covered by " + hit);
    const open = await evalJs(`document.getElementById('genre-sheet').classList.contains('is-open')`);
    if (!open) fail("look picker did not open from " + opener);
    const doneHit = await tap("#genre-done");
    if (doneHit !== "genre-done") fail("Done was covered by " + doneHit);
    const still = await evalJs(`document.getElementById('genre-sheet').classList.contains('is-open')`);
    if (still) fail("look picker stayed open after Done");
  }

  async function switchTab(mobile) {
    if (mobile) {
      await tap("#btn-sidebar");
      const open = await evalJs(`document.documentElement.classList.contains('is-nav-open')`);
      if (!open) fail("section list did not open");
    }
    const hit = await tap('button[data-section="theme"]');
    if (hit === "nav-backdrop") fail("section tab is covered by the dim layer");
    if (hit !== "theme") fail("section tab hit " + hit);
    const panel = await evalJs(`document.querySelector('.panel.is-active') && document.querySelector('.panel.is-active').id`);
    if (panel !== "panel-theme") fail("tab did not switch, still " + panel);
    if (mobile) {
      const drawer = await evalJs(`document.documentElement.classList.contains('is-nav-open')`);
      if (drawer) fail("section list stayed open after a tab");
    }
  }

  await send("Emulation.setDeviceMetricsOverride", { width: 390, height: 844, deviceScaleFactor: 2, mobile: true });
  await send("Emulation.setTouchEmulationEnabled", { enabled: true });

  await prepare(null);
  console.log("phone, fresh storage");
  await openAndCloseLook(true);
  await tap("#splash-continue");
  await switchTab(true);

  const existing = {
    version: 1,
    activeSection: "titlePitch",
    pages: [{ id: "p1", title: "", panels: [{ id: "n1", description: "", dialogue: "" }] }],
  };
  await prepare(existing);
  console.log("phone, existing save");
  if (!(await evalJs(`document.getElementById('onboarding').hidden`))) {
    fail("onboarding opened over an existing room");
  }
  await openAndCloseLook(true);
  await tap("#splash-continue");
  await switchTab(true);

  await send("Emulation.setDeviceMetricsOverride", { width: 1280, height: 800, deviceScaleFactor: 1, mobile: false });
  await prepare(null);
  console.log("desktop, fresh storage");
  await openAndCloseLook(true);
  await tap("#splash-continue");
  await switchTab(false);

  if (!process.exitCode) console.log("look picker and tabs passed");
} catch (err) {
  fail(err && err.stack ? err.stack : String(err));
} finally {
  if (browser) browser.close();
  chrome.kill();
  await new Promise((resolve) => {
    if (chrome.exitCode != null) resolve();
    else chrome.once("exit", resolve);
    setTimeout(resolve, 1500);
  });
  server.close();
  try { rmSync(profile, { recursive: true, force: true }); } catch (err) {}
}

if (process.exitCode) process.exit(process.exitCode);

function waitForJson(url) {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const tick = () => {
      fetch(url).then((res) => res.json()).then(resolve).catch(() => {
        if (Date.now() - started > 8000) reject(new Error("chrome did not start"));
        else setTimeout(tick, 150);
      });
    };
    tick();
  });
}
