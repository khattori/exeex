# Storage Adapters

By default ExEEx reads templates from the file system with
`ExEEx.Adapter.FileStorage`. To load templates from somewhere else, such as
a database, an ETS table or compiled-in strings, write a storage adapter.

## Configuring the adapter

The adapter is read from the application environment each time a template is
compiled:

```elixir
# config/config.exs
config :exeex, adapter: MyApp.TemplateAdapter
```

You can also set it at runtime:

```elixir
Application.put_env(:exeex, :adapter, MyApp.TemplateAdapter)
```

## Writing an adapter

`use ExEEx.Adapter` and implement two functions:

- `expand_path(path, relative_to)` returns the absolute name of `path`,
  relative to the directory `relative_to`. ExEEx uses the result both to read
  the template and to detect cyclic includes, so the same template must always
  expand to the same name.
- `read(path)` returns the template source as a string for an expanded
  `path`. Raise an exception if the template cannot be found; ExEEx does not
  handle errors returned as values.

`use ExEEx.Adapter` provides `expand_path/1` and `read/2` in terms of these
two.

An adapter that serves templates from a map:

```elixir
defmodule MyApp.MemoryAdapter do
  use ExEEx.Adapter

  @templates %{
    "/layout.eex" => ~S'<h1><%= block "title" do %>Untitled<% end %></h1>',
    "/page.eex" => ~S'<%= include "layout.eex" do %><%= block "title" do %>Home<% end %><% end %>'
  }

  @impl true
  def expand_path(path, relative_to), do: Path.expand(path, relative_to)

  @impl true
  def read(path) do
    case Map.fetch(@templates, path) do
      {:ok, source} -> source
      :error -> raise ExEEx.TemplateError, message: "template not found: #{path}"
    end
  end
end
```

```elixir
iex> Application.put_env(:exeex, :adapter, MyApp.MemoryAdapter)
iex> ExEEx.render("/page.eex")
"<h1>Home</h1>"
```

Names inside templates (`include "layout.eex"`) are joined with the directory
of the including template before `expand_path/2` is called, so `/page.eex`
including `layout.eex` reads `/layout.eex`.
