defmodule ExEEx do
  @moduledoc """
  ExEEx is a template engine built on top of `EEx` that adds template
  inclusion, inheritance and macros.

  Everything you can write in an EEx template works in ExEEx. In addition,
  templates can use these directives:

  | Directive | Purpose |
  |---|---|
  | `include` | Insert another template file |
  | `block` | Mark a part of a template that an including template can override |
  | `super` | Render the original content of an overridden block |
  | `def` | Define a reusable macro |
  | `import` | Load macros from another template file |

  ## Examples

  Template parameters are passed as a keyword list and become plain variables
  in the template:

      iex> ExEEx.render_string("Hello, <%= name %>!", name: "world")
      "Hello, world!"

  A block renders its default body unless an including template overrides it:

      iex> ExEEx.render_string(~S'<%= block "title" do %>Untitled<% end %>')
      "Untitled"

  Macros are defined with `def` and called with `@`:

      iex> ExEEx.render_string(~S'<%= def @greet(who) do %>Hi <%= @who %><% end %><%= @greet("Alice") %>')
      "Hi Alice"

  ## Compiling and rendering

  `render/2` and `render_string/2` compile and render in one step. To render
  the same template many times, compile it once with `compile/2` or
  `compile_string/2`, and pass the resulting `ExEEx.Template` to `render/2`.

  Directives are expanded at compile time. Errors in them raise
  `ExEEx.TemplateError`.

  ## Loading templates

  Template files are read through a storage adapter, `ExEEx.Adapter.FileStorage`
  by default. To read templates from somewhere else, implement
  `ExEEx.Adapter` and configure it:

      config :exeex, adapter: MyApp.TemplateAdapter

  ## Guides

    * [Getting Started](getting-started.md)
    * [Template Inheritance](template-inheritance.md)
    * [Macros](macros.md)
    * [Storage Adapters](adapters.md)
    * [Errors and Limitations](errors.md)
  """
  @doc """
  Returns the storage adapter used to read template files.

  The adapter is read from the `:adapter` key of the `:exeex` application
  environment and defaults to `ExEEx.Adapter.FileStorage`.

  ## Examples

      iex> ExEEx.adapter()
      ExEEx.Adapter.FileStorage

  """
  @spec adapter() :: module()
  def adapter() do
    Application.get_env(:exeex, :adapter, ExEEx.Adapter.FileStorage)
  end

  @doc """
  Render template file.

  ## Examples

      iex> ExEEx.render("test/templates/hello.txt", val: "world")
      "Hello, world!\\n"

      iex> ExEEx.render("test/templates/main.txt")
      "This is header\\n---\\nThis is body\\n---\\nThis is footer\\n\\n"

      iex> ExEEx.render("test/templates/main.txt", [{"foo", 3}])
      ** (ExEEx.TemplateError) expected keywords as template parameters

  """
  @spec render(String.t() | ExEEx.Template.t(), keyword()) :: String.t()
  def render(filename, params \\ [])
  def render(%ExEEx.Template{code: code}, params) when is_list(params) do
    if not Keyword.keyword?(params) do
      raise ExEEx.TemplateError, message: "expected keywords as template parameters"
    end
    {result, _binding} = Code.eval_quoted(code, params)
    result
  end
  def render(filename, params) when is_binary(filename) and is_list(params) do
    compile(filename)
    |> render(params)
  end

  @doc """
  Render template string.

  ## Examples

      iex> ExEEx.render_string("Hello, world!")
      "Hello, world!"

      iex> ExEEx.render_string("<%= include \\"test/templates/hello.txt\\" %>OK", val: "world")
      "Hello, world!
      OK"

      iex> ExEEx.render_string("<%= block \\"header\\" do %>This is default header<% end %>")
      "This is default header"

      iex> ExEEx.render_string("<%= block \\"test\\" %>")
      ""

      iex> ExEEx.render_string("<%= block invalid %>")
      ** (ExEEx.TemplateError) block name should be a string literal: nofile:1.5
  """
  @spec render_string(String.t(), keyword()) :: String.t()
  def render_string(template, params \\ []) when is_list(params) do
    compile_string(template)
    |> render(params)
  end

  @doc """
  Compile template file.

  ## Examples

      iex> ExEEx.compile("test/templates/hello.txt").name
      "hello.txt"
  """
  @spec compile(String.t(), keyword()) :: ExEEx.Template.t()
  def compile(filename, opts \\ []) when is_binary(filename) do
    file_path = adapter().expand_path(filename)
    adapter().read(file_path)
    |> compile_string(Keyword.put(opts, :file, file_path))
  end

  @doc """
  Compile template string.

  Paths in `include` and `import` directives are resolved relative to the
  directory of the `:file` option, or to the current working directory if
  `:file` is not given.

  ## Options

    * `:file` - the file name used to resolve relative paths and reported
      in error messages. Defaults to `:nofile`.

  Other options are passed to `EEx.compile_string/2`.

  ## Examples

      iex> ExEEx.compile_string("Hello, world!").name
      :nofile
  """
  @spec compile_string(String.t(), keyword()) :: ExEEx.Template.t()
  def compile_string(source, opts \\ []) when is_binary(source) do
    {dir, name} =
      with nil <- Keyword.get(opts, :file) do
        #
        # インメモリの場合、現在のディレクトリ
        #
        {adapter().expand_path("."), :nofile}
      else
        file ->
          # 絶対パスに変換
          file_path = adapter().expand_path(file)
          #
          # ファイルパスが渡されている場合、ディレクトリとベース名に分割
          #
          ExEEx.Utils.split_path(file_path)
      end
    file_name = to_string(name)
    opts =
      opts
      |> Keyword.put(:file, file_name)
      |> Keyword.put(:dir, dir)
      |> Keyword.put(:includes, [])
      |> Keyword.put(:engine, ExEEx.Engine)
    ExEEx.Engine.BlockStack.init()
    {code, _} =
      EEx.compile_string(source, opts)
      |> ExEEx.Engine.subst_blocks(file_name)
    %ExEEx.Template{
      code: code,
      path: dir,
      name: name
    }
  end
end
