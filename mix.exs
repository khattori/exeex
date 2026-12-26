defmodule ExEEx.MixProject do
  use Mix.Project
  @description """
  Exeex is an Elixir template engine that provides macro, include and inheritance functions.
  It allows you to create reusable templates with dynamic content,
  making it easier to manage and maintain your views in Elixir applications.
  """
  @source_url "https://github.com/khattori/exeex"

  def project do
    [
      app: :exeex,
      version: "0.2.2",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      description: @description,
      package: package(),
      deps: deps(),
      aliases: aliases(),
      name: "ExEEx",
      source_url: @source_url,
      docs: docs(),
      test_coverage: [tool: ExCoveralls],
      dialyzer: dialyzer()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger, :eex]
    ]
  end

  defp package do
    [
      maintainers: ["Kenta Hattori"],
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "getting-started",
      extras: [
        "guides/getting-started.md",
        "guides/template-inheritance.md",
        "guides/macros.md",
        "guides/adapters.md",
        "guides/errors.md",
        "LICENSE"
      ],
      groups_for_extras: [
        Guides: ~r"guides/"
      ]
    ]
  end

  defp dialyzer do
    [
      # dev/test 専用の依存を PLT に含めないよう、lib/ が使うアプリだけを列挙する。
      # 実行時の依存を追加したら、ここにも追加する
      plt_apps: [:erts, :kernel, :stdlib, :elixir, :eex, :logger],
      plt_core_path: "_build/plts",
      plt_local_path: "_build/plts",
      flags: [:error_handling, :extra_return, :missing_return, :unmatched_returns]
    ]
  end

  defp aliases do
    [
      # Tidewave MCP server for coding agents (dev only): http://localhost:4000/tidewave/mcp
      tidewave: "run --no-halt -e 'Agent.start(fn -> Bandit.start_link(plug: Tidewave, port: 4000, ip: :loopback) end)'"
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # {:dep_from_hexpm, "~> 0.3.0"},
      # {:dep_from_git, git: "https://github.com/elixir-lang/my_dep.git", tag: "0.1.0"}
      {:ex_doc, "~> 0.40.1", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18.5", only: :test},
      {:mix_version, "~> 2.4.0", only: [:dev, :test], runtime: false},
      {:tidewave, "~> 0.9", only: :dev},
      {:bandit, "~> 1.0", only: :dev},
    ]
  end
end
