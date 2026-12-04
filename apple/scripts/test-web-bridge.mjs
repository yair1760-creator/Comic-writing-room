import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const repoRoot = join(dirname(fileURLToPath(import.meta.url)), "../..");
const html = readFileSync(join(repoRoot, "index.html"), "utf8");

function fail(message) {
  console.error("FAIL", message);
  process.exitCode = 1;
}

const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map((match) => match[1]);
if (scripts.length < 2) fail("expected the theme script and the app script");
for (const source of scripts) {
  try {
    new vm.Script(source);
  } catch (error) {
    fail(`page script did not parse: ${error.message}`);
  }
}

const start = html.indexOf("/* cwr-native-start */");
const end = html.indexOf("/* cwr-native-end */");
if (start < 0 || end < start) fail("native bridge markers missing");
const bridge = html.slice(start, end);

const sandbox = {
  window: {},
  atob: (value) => Buffer.from(value, "base64").toString("binary"),
  TextDecoder,
  Uint8Array,
};
vm.createContext(sandbox);
vm.runInContext(`${bridge}\nthis.nativeHost = nativeHost; this.decodeBase64Utf8 = decodeBase64Utf8;`, sandbox);

if (sandbox.nativeHost() !== null) fail("browser page should have no native host");
const handler = { postMessage() {} };
sandbox.window.webkit = { messageHandlers: { comicWritingRoom: handler } };
if (sandbox.nativeHost() !== handler) fail("native host should be the message handler");

const decoded = sandbox.decodeBase64Utf8(Buffer.from('{"version":1}', "utf8").toString("base64"));
if (decoded !== '{"version":1}') fail(`base64 decode returned ${decoded}`);

if (!html.includes("var STORAGE_KEY = 'comic-writing-room-v1';")) fail("storage key changed");
if (!html.includes("var ONBOARDING_KEY = 'comic-writing-room-onboarding-seen';")) {
  fail("onboarding flag must use its own key");
}
if (html.includes("onboarding") && html.slice(html.indexOf("function stateForSave"), html.indexOf("function normalizeMoodItem")).includes("ONBOARDING")) {
  fail("onboarding flag leaked into the saved comic");
}
for (const line of [
  "Write it like a comic.",
  "Pages, panels and captions, laid out the way comics are made.",
  "Pick a look for every genre.",
  "Chill, horror, action, sci-fi or noir. Switch anytime.",
  "Your work stays on your device.",
  "Saved right here. Export a backup file and import it anywhere.",
  "Get Started",
]) {
  if (!html.includes(line)) fail(`onboarding copy missing: ${line}`);
}
if (!html.includes("JSON.stringify(payload, null, 2)")) fail("export JSON shape changed");
if (!html.includes("importJsonFile(file)")) fail("import no longer uses importJsonFile");
if (!html.includes("action: 'exportFile'")) fail("export bridge missing");
if (!html.includes("action: 'importJson'")) fail("import bridge missing");
if (!html.includes("!nativeHost()")) fail("service worker still registers inside the app");
if (!html.includes("pageProtocol === 'https:'")) fail("service worker must stay off the app scheme");

const downloadStart = html.indexOf("function downloadFile");
const blobStart = html.indexOf("new Blob([text]", downloadStart);
const nativeReturn = html.indexOf("action: 'exportFile'", downloadStart);
if (!(downloadStart >= 0 && nativeReturn > downloadStart && blobStart > nativeReturn)) {
  fail("native export must run before the browser download");
}

if (process.exitCode) {
  process.exit(process.exitCode);
}
console.log("web bridge checks passed");
