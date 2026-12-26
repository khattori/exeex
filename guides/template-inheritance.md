# Template Inheritance

ExEEx lets you split templates into files and combine them with three
directives: `include`, `block` and `super`. Together they work like layout
inheritance in other template engines: a base template defines the overall
structure, and other templates fill in or replace parts of it.

## include

`include` inserts the rendered content of another template:

```eex
<%# header.eex %>
This is header

<%# main.eex %>
<%= include "header.eex" %>
Hello world
```

Rendering `main.eex` gives:

```text
This is header

Hello world
```

The path must be a **string literal**. A relative path is resolved against
the directory of the template that contains the `include`, so
`include "../shared/header.eex"` works as expected. An absolute path is used
as is.

The included template sees the same variables as the template that includes
it.

## block

`block` marks a named part of a template. On its own, a block simply renders
its body:

```eex
<%# layout.eex %>
<html>
<head><title><%= block "title" do %>My site<% end %></title></head>
<body>
<%= block "content" do %>No content<% end %>
</body>
</html>
```

Rendering `layout.eex` directly uses the default bodies, `My site` and
`No content`.

A block can also be declared without a default. It then renders nothing
unless a template overrides it:

```eex
<%= block "sidebar" %>
```

## Overriding blocks

Give `include` a `do ... end` body, and put `block` definitions inside it.
Each block in the body replaces the block of the same name in the included
template:

```eex
<%# home.eex %>
<%= include "layout.eex" do %>
  <%= block "title" do %>Home<% end %>
  <%= block "content" do %>
  Welcome to my site.
  <% end %>
<% end %>
```

Rendering `home.eex` gives the layout with `Home` as the title and the welcome
text as the content. Only the overriding blocks are taken from the `include`
body; any other text in the body is ignored.

Rules for overriding:

- You can override only blocks that exist in the included template (or in a
  template it includes). Overriding an unknown block raises
  `undefined block name`.
- Each block may be overridden only once in a single `include` body.
  A second override of the same name raises `block "..." already exists`.
- If the included template uses the same block name more than once, the
  override replaces every occurrence.
- Blocks declared without a body (`<%= block "name" %>`) inside an `include`
  body are accepted and override the block with empty content.

## Multiple levels of inheritance

A template that overrides blocks can itself define new blocks, which a third
template can then override:

```eex
<%# super.eex %>
Hello world
<%= block "body" do %>In super<% end %>

<%# sub.eex %>
<%= include "super.eex" do %>
<%= block "body" do %>In sub<%= block "subbody" %><% end %>
<% end %>

<%# subsub.eex %>
<%= include "sub.eex" do %>
<%= block "subbody" do %>(In subsub)<% end %>
<% end %>
```

| Rendered file | Output |
|---|---|
| `super.eex` | `Hello world` / `In super` |
| `sub.eex` | `Hello world` / `In sub` |
| `subsub.eex` | `Hello world` / `In sub(In subsub)` |

Blocks pass through intermediate templates: if `page.eex` only does
`<%= include "layout.eex" %>`, a template that includes `page.eex` can still
override the blocks defined in `layout.eex`.

## super

Inside an overriding block, `super` renders the body of the block being
overridden. Use it to extend a block instead of replacing it:

```eex
<%# super.eex %>
Hello world
<%= block "body" do %>In super<% end %>

<%# sub.eex %>
<%= include "super.eex" do %>
<%= block "body" do %><%= super %>(In sub)<% end %>
<% end %>
```

Rendering `sub.eex` gives:

```text
Hello world
In super(In sub)
```

`super` is only valid inside a block in an `include` body. Anywhere else it
raises `super directive must be in an include block`.

## Cyclic includes

A template that includes itself, directly or through other templates, raises
`detected cyclic include/import` at compile time.
