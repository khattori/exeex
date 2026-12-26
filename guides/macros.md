# Macros

Macros are reusable template snippets with parameters. They are expanded at
compile time, so calling a macro costs nothing at render time.

## Defining a macro

Define a macro with `def` and a name that starts with `@`:

```eex
<%= def @checkbox(name, checked) do %>
<input type="checkbox" name="<%= @name %>"<%= if @checked do %> checked<% end %>>
<% end %>
```

Inside the macro body, the arguments are referred to as `@name`,
`@checked` and so on.

A `def` produces no output. Write it with `<%= def ... do %>`; with
`<% def ... do %>` the template still works, but EEx warns that the contents
of the expression won't be output.

A macro with no arguments can be written with or without parentheses:

```eex
<%= def @copyright do %>(c) 2026 Example<% end %>
<%= def @copyright2() do %>(c) 2026 Example<% end %>
```

## Calling a macro

Call a macro like a function, prefixed with `@`. Parentheses are required,
even when there are no arguments:

```eex
<%= @checkbox("agree", true) %>
<%= @copyright() %>
```

Arguments can be any expression, including template variables:

```eex
<%= @checkbox(field_name, user.subscribed) %>
```

A macro must be defined before it is used. This also applies inside macro
bodies: a macro can call another macro only if that macro is defined (or
imported) above it.

## Default arguments

Give an argument a default value with `\\`:

```eex
<%= def @link(url, text \\ "Click here") do %><a href="<%= @url %>"><%= @text %></a><% end %>
<%= @link("/home") %>
<%= @link("/about", "About us") %>
```

Output:

```text
<a href="/home">Click here</a>
<a href="/about">About us</a>
```

> #### Default value `nil` is not supported {: .warning}
>
> An argument whose value is `nil` is treated as if it were not a macro
> argument, and `@text` then fails to compile. Use another default, such as
> `""`.

## Variables inside a macro

In a macro body:

- `@arg` refers to the macro argument `arg`.
- `@other`, where `other` is not an argument, reads `other` from the
  `:assigns` option passed when rendering:

  ```elixir
  ExEEx.render_string(
    ~S'<%= def @hello(who) do %>Hello <%= @who %> from <%= @site %><% end %><%= @hello("Alice") %>',
    assigns: [site: "example.com"]
  )
  #=> "Hello Alice from example.com"
  ```

- Plain variables, such as `<%= greeting %>`, are the template variables
  passed to `ExEEx.render/2`.

Variables assigned inside a macro body do not leak into the calling template.

## Importing macros

Put shared macros in their own file and load them with `import`:

```eex
<%# macros.eex %>
<%= def @input(type, name) do %><input type="<%= @type %>" name="<%= @name %>"><% end %>

<%# form.eex %>
<% import "macros.eex" %>
<%= @input("text", "email") %>
```

`import` makes the macros of the file available, but does not insert the
file's output. In contrast, `include` inserts the output but does **not**
make the file's macros available.

The path rules are the same as for `include`: a string literal, resolved
relative to the directory of the importing template.

### Namespaces

To avoid name clashes, import macros into a namespace with `as:` and call
them with `namespace::@macro(...)`:

```eex
<% import "macros.eex", as: form %>
<%= form::@input("text", "email") %>
```

Macros imported into a namespace are not available without the prefix.

## Errors

| Message | Cause |
|---|---|
| `duplicate macro definition: NAME` | Two macros with the same name in one template |
| `duplicate macro argument: ARG` | The same argument name appears twice in a `def` |
| `undefined macro: NAME/ARITY` | No macro with that name accepts that many arguments |
| `undefined namespace: NS` | `NS::@macro()` used without `import ..., as: NS` |
| `invalid macro import` | `import` used with something other than a path string and optional `as:` |
