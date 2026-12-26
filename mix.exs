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
      version: "0.2.1",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      description: @description,
      package: package(),
      deps: deps(),
      name: "ExEEx",
      source_url: @source_url,
      docs: docs(),
      test_coverage: [tool: ExCoveralls]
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

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # {:dep_from_hexpm, "~> 0.3.0"},
      # {:dep_from_git, git: "https://github.com/elixir-lang/my_dep.git", tag: "0.1.0"}
      {:ex_doc, "~> 0.40.1", only: :dev, runtime: false},
      {:excoveralls, "~> 0.18.5", only: :test},
      {:mix_version, "~> 2.4.0", only: [:dev, :test], runtime: false},
    ]
  end
end
