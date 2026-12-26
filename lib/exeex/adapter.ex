defmodule ExEEx.Adapter do
  @moduledoc """
  Specifies the minimal API required from storage adapters.

  A storage adapter tells ExEEx how to resolve template names and how to read
  template sources. The default adapter is `ExEEx.Adapter.FileStorage`.
  Configure another one with:

      config :exeex, adapter: MyApp.TemplateAdapter

  `use ExEEx.Adapter` declares the behaviour and provides `expand_path/1` and
  `read/2` in terms of `expand_path/2` and `read/1`, so an adapter only needs
  to implement those two. See the [Storage Adapters](adapters.md) guide for an
  example.
  """

  @doc """
  Returns the absolute name of `filepath`, relative to the directory
  `rootdir`.

  The same template must always expand to the same name, because ExEEx uses
  it to detect cyclic includes.
  """
  @callback expand_path(filepath :: String.t, rootdir :: String.t) :: String.t

  @doc """
  Returns the absolute name of `filepath`, relative to the current directory.
  """
  @callback expand_path(filepath :: String.t) :: String.t

  @doc """
  Reads the template `filepath`, relative to the directory `rootdir`.
  """
  @callback read(filepath :: String.t, rootdir :: String.t) :: String.t

  @doc """
  Reads the template at the expanded path `filepath` and returns its source.

  Raises an exception if the template cannot be read.
  """
  @callback read(filepath :: String.t) :: String.t


  defmacro __using__(_opts) do
    quote do
      @behaviour ExEEx.Adapter

      def expand_path(filepath) do
        expand_path(filepath, ".")
      end

      def read(filepath, rootdir) do
        expand_path(filepath, rootdir)
        |> read()
      end

      defoverridable ExEEx.Adapter
   end
  end
end
