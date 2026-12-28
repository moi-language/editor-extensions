import { readFileSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { spawn } from "node:child_process";
import { deepStrictEqual } from "node:assert";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(import.meta.url);
const { MANIFEST_FILENAMES, managedLaunch, serverLaunch, SOURCE_LANGUAGE_ID } = require(path.join(root, "vscode/out/lspContract.js"));
deepStrictEqual(MANIFEST_FILENAMES.slice(0, 2), ["moilang.properties", "moislang.properties"]);
for (const file of ["vscode/package.json", "textmate/package.json"]) {
  const [language] = require(path.join(root, file)).contributes.languages;
  deepStrictEqual(language.id, "moislang");
  deepStrictEqual(language.aliases[0], "Moi");
}
const zed = readFileSync(path.join(root, "zed/extension.toml"), "utf8");
assert(zed.includes('"Moi" = "moislang"'), "Zed must map Moi to the stable LSP ID");
const plugin = readFileSync(path.join(root, "jetbrains/src/main/resources/META-INF/plugin.xml"), "utf8");
assert(plugin.includes("<name>Moi</name>"), "JetBrains must display Moi");
const managed = managedLaunch(undefined, ["--stdio"]);
assert(managed.args.some(arg => arg.endsWith(process.platform === "win32" ? "server.ps1" : "server.sh")), "missing automatic installer");
deepStrictEqual(managed.args.slice(-1), ["--stdio"]);
deepStrictEqual(managedLaunch("/custom/server", ["--stdio"]), { command: "/custom/server", args: ["--stdio"] });

function fail(message) {
  console.error(message);
  process.exit(1);
}

function assert(condition, message) {
  if (!condition) fail(message);
}

function frame(message) {
  const body = Buffer.from(JSON.stringify(message), "utf8");
  return Buffer.concat([Buffer.from(`Content-Length: ${body.length}\r\n\r\n`, "utf8"), body]);
}

function readMessages(child) {
  return new Promise((resolve, reject) => {
    let buffer = Buffer.alloc(0);
    const messages = [];
    const timer = setTimeout(() => {
      child.kill();
      reject(new Error(`timed out after ${messages.length} messages`));
    }, 4000);
    child.stdout.on("data", (chunk) => {
      buffer = Buffer.concat([buffer, chunk]);
      for (;;) {
        const headerEnd = buffer.indexOf("\r\n\r\n");
        if (headerEnd < 0) return;
        const header = buffer.subarray(0, headerEnd).toString("utf8");
        const match = /content-length:\s*(\d+)/i.exec(header);
        if (!match) {
          clearTimeout(timer);
          reject(new Error(`missing Content-Length in ${header}`));
          return;
        }
        const length = Number(match[1]);
        const start = headerEnd + 4;
        if (buffer.length < start + length) return;
        messages.push(JSON.parse(buffer.subarray(start, start + length).toString("utf8")));
        buffer = buffer.subarray(start + length);
      }
    });
    child.on("error", (error) => {
      clearTimeout(timer);
      reject(error);
    });
    child.on("close", (code) => {
      clearTimeout(timer);
      if (code !== 0) reject(new Error(`server exited ${code}`));
      else resolve(messages);
    });
  });
}

const sample = "package demo\n\nfunc hello(): int {\n    return 1\n}\n";
const changed = `${sample}func years(count: int): int { return count }\nfunc main(): int { return years(18) }\n`;
const uri = "file:///tmp/demo/main.moi";
function requests(idBase) {
  return [
    {
      jsonrpc: "2.0",
      id: idBase,
      method: "initialize",
      params: {
        processId: process.pid,
        rootUri: "file:///tmp/demo",
        capabilities: {},
        workspaceFolders: [{ uri: "file:///tmp/demo", name: "demo" }],
      },
    },
    { jsonrpc: "2.0", method: "initialized", params: {} },
    {
      jsonrpc: "2.0",
      method: "textDocument/didOpen",
      params: { textDocument: { uri, languageId: SOURCE_LANGUAGE_ID, version: 1, text: sample } },
    },
    {
      jsonrpc: "2.0",
      method: "textDocument/didChange",
      params: {
        textDocument: { uri, version: 2 },
        contentChanges: [{ text: changed }],
      },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 1,
      method: "textDocument/completion",
      params: { textDocument: { uri }, position: { line: 3, character: 4 } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 2,
      method: "textDocument/hover",
      params: { textDocument: { uri }, position: { line: 2, character: 5 } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 3,
      method: "textDocument/definition",
      params: { textDocument: { uri }, position: { line: 2, character: 5 } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 4,
      method: "textDocument/references",
      params: { textDocument: { uri }, position: { line: 2, character: 5 }, context: { includeDeclaration: true } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 5,
      method: "textDocument/documentSymbol",
      params: { textDocument: { uri } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 6,
      method: "textDocument/signatureHelp",
      params: { textDocument: { uri }, position: { line: 3, character: 4 } },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 7,
      method: "textDocument/codeAction",
      params: {
        textDocument: { uri },
        range: { start: { line: 2, character: 5 }, end: { line: 2, character: 10 } },
        context: { diagnostics: [] },
      },
    },
    {
      jsonrpc: "2.0",
      id: idBase + 9,
      method: "textDocument/inlayHint",
      params: {
        textDocument: { uri },
        range: { start: { line: 6, character: 0 }, end: { line: 7, character: 0 } },
      },
    },
    { jsonrpc: "2.0", id: idBase + 8, method: "shutdown", params: null },
    { jsonrpc: "2.0", method: "exit" },
  ];
}

deepStrictEqual(serverLaunch(), { command: "mois-lsp", args: [] });
deepStrictEqual(serverLaunch("/custom path/other", ["--config", "a b"]), {
  command: "/custom path/other", args: ["--config", "a b"],
});
const launch = process.env.LSP_TEST_COMMAND
  ? serverLaunch(process.env.LSP_TEST_COMMAND)
  : serverLaunch(process.execPath, [path.join(root, "scripts/fake-server.mjs")]);
async function session(launch, env) {
  const child = spawn(launch.command, launch.args, { stdio: ["pipe", "pipe", "inherit"], env });
  const output = readMessages(child);
  child.stdin.end(Buffer.concat(requests(1).map(frame)));
  const messages = await output;
  const response = id => messages.find(m => m.id === id);
  assert(response(1)?.result?.capabilities, "initialize failed");
  if (response(1).result.capabilities.inlayHintProvider) {
    const hint = response(10)?.result?.[0];
    assert(hint?.label === "count:" && hint.kind === 2, "missing literal parameter name");
    deepStrictEqual(hint.position, { line: 6, character: changed.split("\n")[6].indexOf("18") });
  }
  assert(messages.some(m => m.method === "textDocument/publishDiagnostics"), "missing diagnostics");
  assert(response(2)?.result && response(3)?.result?.contents, "completion or hover failed");
  assert(response(9)?.result === null, "shutdown failed");
}

await session(launch, process.env);
console.log("PASS external stdio client session");
const dir = mkdtempSync(path.join(tmpdir(), "managed lsp "));
try {
  const win = process.platform === "win32";
  writeFileSync(path.join(dir, win ? "mois-lsp.cmd" : "mois-lsp"),
    win ? '@echo off\r\n"%TEST_NODE%" "%TEST_SERVER%"\r\n'
        : '#!/bin/sh\nexec "$TEST_NODE" "$TEST_SERVER"\n', { mode: 0o700 });
  await session(managedLaunch(), {
    ...process.env, PATH: dir + path.delimiter + process.env.PATH,
    TEST_NODE: process.execPath, TEST_SERVER: path.join(root, "scripts/fake-server.mjs"),
  });
  console.log("PASS managed stdio client session");
} finally {
  rmSync(dir, { recursive: true, force: true });
}
