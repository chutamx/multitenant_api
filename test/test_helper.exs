# Configurar ExUnit
ExUnit.start()

# Configurar el sandbox de Ecto
:ok = Ecto.Adapters.SQL.Sandbox.checkout(MultitenantApi.Repo)
Ecto.Adapters.SQL.Sandbox.mode(MultitenantApi.Repo, :manual)

# Permitir conexiones concurrentes para migraciones
Ecto.Adapters.SQL.Sandbox.allow(MultitenantApi.Repo, self(), Process.whereis(MultitenantApi.Repo))