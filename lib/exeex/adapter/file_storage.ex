defmodule ExEEx.Adapter.FileStorage do
  @moduledoc """
  The default storage adapter, which reads templates from the file system.

  Paths are expanded with `Path.expand/2` and read with `File.read!/1`, so a
  missing file raises `File.Error`.
  """
  use ExEEx.Adapter

  def expand_path(path, relative_to), do: Path.expand(path, relative_to)
  def read(filepath), do: File.read!(filepath)
end
