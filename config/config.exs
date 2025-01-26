# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :multitenant_api,
  ecto_repos: [MultitenantApi.Repo]

# Configuración del repositorio
config :multitenant_api, MultitenantApi.Repo,
  migration_default_prefix: "public",
  migration_timestamps: [type: :naive_datetime_usec]

# Configures the endpoint
config :multitenant_api, MultitenantApiWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: MultitenantApiWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MultitenantApi.PubSub,
  live_view: [signing_salt: "Hs+Hs+Hs"]

# Guardian configuration
config :multitenant_api, MultitenantApi.Auth.Guardian,
  issuer: "multitenant_api",
  secret_key: "YOUR_SECRET_KEY_HERE" # Cambia esto en producción usando variables de entorno

# Configures Guardian for JWT tokens
config :multitenant_api, MultitenantApi.Guardian,
  issuer: "multitenant_api",
  secret_key: "YOUR_SECRET_KEY_HERE" # Cambia esto en producción

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
