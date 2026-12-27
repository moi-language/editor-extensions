import { strict as assert } from "node:assert";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(new URL("../vscode/package.json", import.meta.url));
// The display name can change independently of the installed extension and LSP IDs.
for (const client of ["vscode", "textmate"]) {
  const manifest = require(`../${client}/package.json`);
  const language = manifest.contributes.languages.find(entry => entry.extensions?.includes(".moi"));
  assert.equal(language.id, "moislang");
  assert.equal(language.aliases[0], "Moi");
}
const textmate = require("vscode-textmate");
const onig = require("vscode-oniguruma");
await onig.loadWASM(readFileSync(require.resolve("vscode-oniguruma/release/onig.wasm")));
const file = new URL("../vscode/generated/syntaxes/snovalang.tmLanguage.json", import.meta.url);
assert.equal(JSON.parse(readFileSync(file, "utf8")).name, "Moi");
const registry = new textmate.Registry({
  onigLib: Promise.resolve(onig),
  loadGrammar: async () => textmate.parseRawGrammar(readFileSync(file, "utf8"), file.pathname),
});
const grammar = await registry.loadGrammar("source.snova");
const source = `public enum UserError : Error {
    AgeLowerThanEighteen(int8)
    WrongPassword // UserError.Ignored
    public method code(): int32 {
        return match this {
            UserError.AgeLowerThanEighteen(_) -> 18,
            UserError.WrongPassword -> 17,
        }
    }
}
enum Outcome<T> { Good(T), Bad }
let wide: uint128 = 0
let now = LocalDate.now()!
let text = "UserError.Skipped ->"
`;
let stack = textmate.INITIAL;
const tokens = [];
for (const line of source.split("\n")) {
  const result = grammar.tokenizeLine(line, stack);
  stack = result.ruleStack;
  for (const token of result.tokens) {
    tokens.push([line.slice(token.startIndex, token.endIndex), token.scopes.at(-1)]);
  }
}
const words = scope => tokens.filter(token => token[1] === scope).map(token => token[0]);
assert.deepEqual(words("constant.other.enum.snova"), [
  "AgeLowerThanEighteen", "WrongPassword", "AgeLowerThanEighteen", "WrongPassword", "Good", "Bad",
]);
assert.deepEqual(words("entity.name.type.enum.snova"), ["UserError", "UserError", "UserError", "Outcome"]);
assert.deepEqual(words("support.type.primitive.snova"), ["int8", "int32", "uint128"]);
assert.deepEqual(words("entity.name.function.snova"), ["code", "now"]);
assert.ok(words("entity.name.type.snova").includes("LocalDate"));
console.log("TextMate enum highlighting passed");
