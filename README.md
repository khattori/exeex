# ExEEx

ExEEx is an Elixir template engine with macro and template import and
inheritance capabilities.

## Documentation

API reference and guides are available on [HexDocs](https://hexdocs.pm/exeex).
The guides are also in the [`guides/`](guides/) directory:

- [Getting Started](guides/getting-started.md): installation, rendering, template variables
- [Template Inheritance](guides/template-inheritance.md): `include`, `block` and `super`
- [Macros](guides/macros.md): defining macros with `def` and sharing them with `import`
- [Storage Adapters](guides/adapters.md): loading templates from somewhere other than the file system
- [Errors and Limitations](guides/errors.md): error messages and known limitations


# Usage

      iex> ExEEx.render_string("foo <%= bar %>", bar: "baz")
      "foo baz"

      iex> ExEEx.render("template_file.eex", bar: "baz")
      "foo baz"


## Include directive

The include directive is used to include another template file.

main.eex:

      <%= include "header.eex" %>
      Hello world

header.eex:

      This is header

The rendering output of main.eex is as follows:

      This is header
      Hello world

## Block directive

The block directive is used to override part of the included text.

super.eex:

      Hello world
      <%= block "body" do %>In super<% end %>

sub.eex:

      <%= include "super.eex" do %>
      <%= block "body" do %>In sub<%= block "subbody" %><% end %>
      <% end %>

subsub.eex:

      <%= include "sub.eex" do %>
      <%= block "subbody" do %>(In subsub)<% end %>
      <% end %>

The rendering output of super.eex is as follows:

      Hello World
      In super

The rendering output of sub.eex is as follows:

      Hello World
      In sub

The rendering output of subsub.eex is as follows:

      Hello World
      In sub(In subsub)

## Super directive

The super directive is used to refer to an included template block.

super.eex:

      Hello world
      <%= block "body" do %>In super<% end %>

sub.eex:

      <%= include "super.eex" do %>
      <%= block "body" do %><%= super %>(In sub)<% end %>
      <% end %>

The rendering output of sub.eex is as follows:

      Hello World
      In super(In sub)

## Macro directive

The macro directive defines a macro. Inside the macro body, arguments are
referred to as `@name`.

    <%= def @checkbox_input(name, checked, disabled) do %>
    <input type="checkbox" name="<%= @name %>" id="id_<%= @name %>" <%= if @checked do %>checked<% end %> <%= if @disabled do %>disabled<% end %>>
    <% end %>

Using macros (parentheses are required):

    <%= @checkbox_input("agree", true, false) %>

## Import macros

Import macros defined in another file (here, `macro_defs.txt` contains the
`checkbox_input` macro above):

    <% import "macro_defs.txt" %>
    <%= @checkbox_input("agree", true, false) %>

or import macros into specified namespace.

    <% import "macro_defs.txt", as: view %>
    <%= view::@checkbox_input("agree", true, false) %>
