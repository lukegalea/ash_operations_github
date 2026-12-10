defmodule AshOperationsGithub.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/lukegalea/ash_operations_github"

  def project do
    [
      app: :ash_operations_github,
      version: @version,
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description:
        "GitHub's declared operations for AshOperations: the vendored OpenAPI spec, " <>
          "one HTTP transport and a resource macro that injects the declarations.",
      package: package(),
      docs: docs(),
      dialyzer: [plt_local_path: "priv/plts", plt_core_path: "priv/plts", plt_add_apps: [:mix]]
    ]
  end

  def application, do: [extra_applications: [:logger]]

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      licenses: ["MIT"],
      files:
        ~w(lib priv documentation mix.exs README.md CHANGELOG.md LICENSE usage-rules.md .formatter.exs),
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: [{"README.md", title: "Home"}, "usage-rules.md", "CHANGELOG.md"],
      groups_for_extras: [
        "About AshOperationsGithub": ["usage-rules.md", "CHANGELOG.md"]
      ]
    ]
  end

  defp deps do
    [
      {:ash, "~> 3.39"},
      {:ash_operations,
       github: "lukegalea/ash_operations",
       ref: "c9bc0820cfe473600d7b1c28e2c5f792c547c238",
       override: true},
      {:spark, "~> 2.7"},
      {:jason, "~> 1.4"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.34", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end
end
