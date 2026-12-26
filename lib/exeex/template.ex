defmodule ExEEx.Template do
  @moduledoc """
  A compiled template, returned by `ExEEx.compile/2` and
  `ExEEx.compile_string/2` and accepted by `ExEEx.render/2`.

  Fields:

    * `:code` - the compiled Elixir code
    * `:path` - the directory of the template file, or the current working
      directory for templates compiled from a string
    * `:name` - the base name of the template file, or `:nofile` for
      templates compiled from a string
  """
  @enforce_keys [:code, :path, :name]
  defstruct code: nil, path: "", name: ""
  @type t :: %__MODULE__{code: Macro.t, path: String.t, name: String.t | :nofile}

  defimpl Inspect do
    def inspect(%{path: path, name: :nofile}, _opts) do
      "#Template<#{path}:nofile>"
    end
    def inspect(%{path: path, name: name}, _opts) do
      "#Template<#{path}/#{name}>"
    end
  end
end
