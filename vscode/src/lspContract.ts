import * as path from "path";

export function managedLaunch(command?: string, args?: string[]) {
  const launch = serverLaunch(command, args);
  if (launch.command !== "mois-lsp") return launch;
  const bootstrap = path.resolve(__dirname, "../bootstrap");
  if (process.platform === "win32") {
    return {
      command: path.join(process.env.SystemRoot || "C:\\Windows", "System32", "WindowsPowerShell", "v1.0", "powershell.exe"),
      args: ["-NoProfile", "-NonInteractive", "-File", path.join(bootstrap, "server.ps1"), ...launch.args],
    };
  }
  return { command: "/bin/sh", args: [path.join(bootstrap, "server.sh"), ...launch.args] };
}

export const MANIFEST_FILENAMES = ["moislang.properties", "mod.sns", "snova.sns", "snova.mod", "snova.toml", "Snovalang.toml"];
export const SOURCE_LANGUAGE_ID = "moislang";

export function documentSelector() {
  return [{ scheme: "file", language: SOURCE_LANGUAGE_ID, pattern: "**/*.moi" }];
}

export function serverLaunch(path = "mois-lsp", args: string[] = []) {
  if (!Array.isArray(args) || args.some(arg => typeof arg !== "string")) {
    throw new Error("mois.lsp.args must contain strings");
  }
  return { command: path.trim() || "mois-lsp", args: [...args] };
}

export function lensArgs(file: string, test: boolean, filter?: unknown): string[] | undefined {
  if (!file.endsWith(".moi") || test !== file.endsWith(".test.moi")) return;
  if (filter === undefined) return [test ? "test" : "run", file];
  if (!test || typeof filter !== "string" || !filter || filter.startsWith("-") || filter.includes("\0")) return;
  return ["test", file, "--filter", filter];
}
