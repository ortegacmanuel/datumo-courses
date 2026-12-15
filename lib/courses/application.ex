defmodule Courses.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      CoursesWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:courses, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Courses.PubSub},
      # Start a worker by calling: Courses.Worker.start_link(arg)
      # {Courses.Worker, arg},
      # The event store: files, no database. Before the Endpoint, so
      # nothing serves a request against a store that isn't up.
      {Fact.Supervisor, databases: [Application.get_env(:courses, :fact_path, "data/fact_db")]},
      # The automations of the model, each a `Datumo.Processor`.
      {Datumo.App,
       model: Courses.Model,
       store: &fact_db/0,
       personal: Application.fetch_env!(:courses, :personal),
       config: Application.get_env(:courses, Datumo.App, [])},
      # Start to serve requests, typically the last entry
      CoursesWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Courses.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @doc "The FACT database id, once the store can take an append."
  def fact_db, do: Datumo.Store.Fact.database_id!("fact_db")

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    CoursesWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
