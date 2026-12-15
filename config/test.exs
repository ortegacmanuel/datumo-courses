import Config

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :courses, CoursesWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "Q2K5isf6szJR4gcP9wEX0b386w3gEdSX4XC5MRwEu0/9OPkjFU6Azb6KVsxfGZGB",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

# Its own store, emptied before every run (the `test` alias).
config :courses, fact_path: "data/test/fact_db"

# The scenarios run in memory; the automations don't run in the background.
config :courses, Datumo.App, start?: false

# The vault in memory: every run of the suite starts clean, as the store does.
config :courses, :personal,
  vault: {Datumo.Vault.Memory, []},
  secret: "ifJFHwLRtVOSF3qAPlK7kIoRCD/O27siiz6ghRWRsqs="
