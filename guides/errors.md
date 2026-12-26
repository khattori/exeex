# Errors and Limitations

## Template errors

Errors in template syntax raise `ExEEx.TemplateError` at compile time, that
is, when you call `ExEEx.compile/2`, `ExEEx.compile_string/2`, or one of the
render functions. Most messages end with the location of the problem as
`FILE:LINE.COLUMN`. For templates compiled from a string, `FILE` is `nofile`.

```elixir
iex> ExEEx.render_string("<%= block invalid %>")
** (ExEEx.TemplateError) block name should be a string literal: nofile:1.5
```

| Message | Cause |
|---|---|
| `include parameter should be a string literal` | `include` was given a variable or expression instead of a path string |
| `block name should be a string literal` | `block` was given a variable or expression instead of a name string |
| `undefined block name: NAME` | An `include` body overrides a block that the included template does not have |
| `block "NAME" already exists` | The same block is overridden twice in one `include` body |
| `super directive must be in an include block` | `super` used outside an overriding block |
| `detected cyclic include/import: PATH` | A template includes or imports itself, directly or indirectly |
| `expected keywords as template parameters` | The parameters passed to a render function are not a keyword list |

Macro errors are listed in [Macros](macros.md#errors).

## Other errors

- A missing template file raises `File.Error` from the default file system
  adapter. Other adapters raise their own exceptions.
- Errors in the Elixir code inside `<%= ... %>` (undefined variables, syntax
  errors) are reported by the Elixir compiler as usual.

## Limitations

- Directive arguments (`include` and `import` paths, `block` names) must be
  string literals. They are resolved at compile time, so they cannot depend on
  template variables.
- EEx assigns (`<%= @name %>`) are not supported outside macro bodies. Use
  plain variables instead.
- A macro argument cannot default to `nil`.
- Compilation keeps some state in the process dictionary of the calling
  process. Compiling different templates concurrently in separate processes
  is fine; a single compilation must not be split across processes.
