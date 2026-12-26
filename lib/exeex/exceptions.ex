defmodule ExEEx.TemplateError do
  @moduledoc """
  Raised when a template contains an invalid directive.

  Most messages end with the location of the problem as `FILE:LINE.COLUMN`.
  See the [Errors and Limitations](errors.md) guide for the list of messages.
  """
  defexception [:message]
end
