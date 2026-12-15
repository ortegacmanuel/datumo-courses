defmodule Courses.MixProject do
  use Mix.Project

  def project do
    [
      app: :courses,
      version: "0.1.0",
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),
      listeners: [Phoenix.CodeReloader]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {Courses.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      # The framework: the model, its slices, scenarios, transports.
      {:datumo, path: "../datumo", override: true},
      # Its pages: forms, tables and navigation from the model.
      {:datumo_live, path: "../datumo/live"},
      # Accounts, sign-in and sessions, as a pack of the model.
      {:datumo_auth, path: "../datumo/packs/auth"},
      {:datumo_mail, path: "../datumo/capabilities/mail", override: true},
      # The event store: files, no database.
      {:fact, "~> 0.4.2"},
      # Commands are Ecto embedded schemas, and forms over them: cast and
      # validated, no database.
      {:ecto, "~> 3.12"},
      {:phoenix_ecto, "~> 4.5"},
      {:phoenix, "~> 1.8.8"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_view, "~> 1.2.0"},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.3", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:gettext, "~> 1.0"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.2.0"},
      {:bandit, "~> 1.5"}
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "datumo.setup", "assets.setup", "assets.build"],
      # Every run starts from an empty test store.
      test: ["datumo.reset", "datumo.setup", "test"],
      # The store exists before the server reads it.
      "phx.server": ["datumo.setup", "phx.server"],
      # The app and the Datumo IDE attached to it (`mix datumo.dev`).
      dev: ["datumo.dev"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["compile", "tailwind courses", "esbuild courses"],
      "assets.deploy": [
        "tailwind courses --minify",
        "esbuild courses --minify",
        "phx.digest"
      ],
      precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]
    ]
  end
end
