# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     MultitenantApi.Repo.insert!(%MultitenantApi.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

alias MultitenantApi.Tenants.TenantManager
alias MultitenantApi.Seeds.TenantSeeds

defmodule Seeds do
  def create_tenant_if_not_exists(name) do
    case MultitenantApi.Tenants.SchemaManager.get_tenant_by_name(name) do
      nil ->
        {:ok, tenant} = MultitenantApi.Tenants.create_tenant(%{
          name: name,
          schema_name: name
        })
        tenant
      tenant -> tenant
    end
  end
end

# Crear tenants por defecto
Seeds.create_tenant_if_not_exists("main")
