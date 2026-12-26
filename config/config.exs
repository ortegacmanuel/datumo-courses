# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :courses,
  generators: [timestamp_type: :utc_datetime]

# Configure the endpoint
config :courses, CoursesWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: CoursesWeb.ErrorHTML, json: CoursesWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Courses.PubSub,
  live_view: [signing_salt: "GBsar5tc"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  courses: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.3.0",
  courses: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# The architecture rules (`Datumo.Rules`) and what the Datumo tasks read:
# `model:` is the event model. `strict:` holds warning rules as errors: the
# scenarios' example values cast exactly to their types and their e-mail
# addresses use domains kept for examples; every command and event is
# derived from its line or the app's own (`own(…)`).
config :courses, Datumo.Rules,
  model: Courses.Model,
  strict: [
    :example_types,
    :example_emails,
    :stories,
    :carry,
    :left_only,
    :reads_once,
    :view_reads,
    :derived_modules
  ]

# "Available now" (Datumo.Available, experimental): each action on a home,
# and each row's links, is tried first; what the decider would refuse is
# shown greyed out with why (`show_refused`), what has nothing to do goes.
config :courses, Datumo.Available, enabled: true, show_refused: true

# Landing from the story (Datumo 0.7.98, experimental): after an action, the
# view the story tells right after it (enrolling lands on My courses), then
# the derived landing.
config :courses, Datumo.Loop, landing: :story

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
