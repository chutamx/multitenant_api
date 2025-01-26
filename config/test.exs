import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :multitenant_api, MultitenantApi.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "multitenant_api_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 20,
  queue_target: 10000,
  queue_interval: 5000,
  ownership_timeout: :infinity,
  timeout: :infinity,
  pool_timeout: :infinity

# Configuración específica para pruebas
config :multitenant_api,
  ecto_repos: [MultitenantApi.Repo],
  tenant_migration_prefix: "public"

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :multitenant_api, MultitenantApiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "your_test_secret_key_base_here",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Reduce bcrypt rounds for faster tests
config :bcrypt_elixir, :log_rounds, 4
