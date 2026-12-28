# Moi for Zed

If you previously customized `languages.Moislang`, rename that key to `languages.Moi`. The language server key remains `mois`.

Open a `.moi` file to reuse `mois-lsp` or [install it automatically](../README.md#installation). To override the command, use the following in Zed settings.

```json
{
  "lsp": {
    "mois": {
      "binary": {
        "path": "/absolute/path/to/mois-lsp",
        "arguments": []
      }
    }
  }
}
```

Use `"languages": { "Moi": { "language_servers": [] } }` for syntax support alone. Run `cargo build --release --locked` to compile the client for wasm32-wasip2.

## Parameter hints

With Moi LSP 1.2.1 or newer, enable hints for Moi files in Zed settings.

```json
{
  "languages": {
    "Moi": {
      "inlay_hints": { "enabled": true, "show_parameter_hints": true }
    }
  }
}
```

For `date.minusYears(18)`, Zed shows `count:` before the literal.
Hover over the method or constructor to inspect all parameter names and types.
Hover over an enum to see its variants, or over a variant to see its enum and payload.
