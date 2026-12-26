# Getting Started

ExEEx is a template engine built on top of Elixir's
[EEx](https://hexdocs.pm/eex/EEx.html). Everything you can write in an EEx
template works in ExEEx, and ExEEx adds a few directives for building
templates out of reusable parts:

| Directive | Purpose | Guide |
|---|---|---|
| `include` | Insert another template file | [Template Inheritance](template-inheritance.md) |
| `block` | Mark a part of a template that an including template can override | [Template Inheritance](template-inheritance.md) |
| `super` | Refer to the original content of an overridden block | [Template Inheritance](template-inheritance.md) |
| `def` | Define a reusable macro | [Macros](macros.md) |
| `import` | Load macros from another template file | [Macros](macros.md) |

## Installation

Add `:exeex` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:exeex, "~> 0.2"}
  ]
end
```

Then run `mix deps.get`.

## Rendering a string

`ExEEx.render_string/2` compiles and renders a template given as a string.
The second argument is a keyword list of variables available in the template:

```elixir
iex> ExEEx.render_string("Hello, <%= name %>!", name: "world")
"Hello, world!"
```

## Rendering a file

`ExEEx.render/2` does the same for a template file:

```eex
<%# templates/hello.eex %>
Hello, <%= name %>!
<%= for item <- items do %>
- <%= item %>
<% end %>
```

```elixir
iex> ExEEx.render("templates/hello.eex", name: "world", items: ["a", "b"])
```

Relative paths are resolved against the current working directory.
Paths used *inside* a template (for `include` and `import`) are resolved
against the directory of the template that contains them.

## Template variables

Template parameters must be a keyword list. Each key becomes a plain variable
in the template, and the variables are also visible in every included
template:

```eex
<%# templates/page.eex %>
<%= include "greeting.eex" %>

<%# templates/greeting.eex %>
Hi <%= name %>
```

```elixir
iex> ExEEx.render("templates/page.eex", name: "Alice")
"Hi Alice\n\n"
```

> #### Use plain variables, not `@assigns` {: .warning}
>
> Outside a macro body, ExEEx does not support EEx assigns such as
> `<%= @name %>`: compilation fails with
> `cannot invoke @/1 outside module`. Write `<%= name %>` and pass
> `name: ...` instead. Inside a macro body, `@name` refers to a macro
> argument; see [Macros](macros.md).

## Compiling once, rendering many times

Compiling reads every included and imported file and expands all directives.
If you render the same template repeatedly, compile it once with
`ExEEx.compile/2` (or `ExEEx.compile_string/2`) and pass the resulting
`%ExEEx.Template{}` to `ExEEx.render/2`:

```elixir
template = ExEEx.compile("templates/hello.eex")

ExEEx.render(template, name: "Alice", items: [])
ExEEx.render(template, name: "Bob", items: ["x"])
```

Changes to template files after compilation are not picked up until you
compile again.

## Next steps

- [Template Inheritance](template-inheritance.md): build pages from layouts
  with `include`, `block` and `super`.
- [Macros](macros.md): define reusable snippets with `def` and share them
  with `import`.
- [Storage Adapters](adapters.md): load templates from somewhere other than
  the file system.
- [Errors and Limitations](errors.md): what the error messages mean.
