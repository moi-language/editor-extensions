# Moislang for Zed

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

Use `"languages": { "Moislang": { "language_servers": [] } }` for syntax support alone. Run `cargo build --release --locked` to compile the client for wasm32-wasip2.

## Parameter hints

With Mois LSP 1.2.1 or newer, enable hints for Moi files in Zed settings.

```json
{
  "languages": {
    "Moislang": {
      "inlay_hints": { "enabled": true, "show_parameter_hints": true }
    }
  }
}
```

For `date.minusYears(18)`, Zed shows `count:` before the literal.
Hover over the method or constructor to inspect all parameter names and types.
Hover over an enum to see its variants, or over a variant to see its enum and payload.
