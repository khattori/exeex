defmodule ExEEx.Utils do
  @moduledoc false
  def split_path(path), do: {Path.dirname(path), Path.basename(path)}
end
