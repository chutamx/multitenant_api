defmodule MultitenantApiWeb.Plugs.TenantPlug do
  import Plug.Conn
  alias MultitenantApi.Repo
  alias MultitenantApi.Tenants.Tenant

  def init(opts), do: opts

  def call(conn, _opts) do
    tenant = get_tenant_from_request(conn)

    case tenant do
      nil ->
        conn
        |> put_status(:unauthorized)
        |> Phoenix.Controller.json(%{error: "Tenant no encontrado"})
        |> halt()

      tenant ->
        Repo.set_tenant_prefix(tenant.schema_name)
        assign(conn, :current_tenant, tenant)
    end
  end

  defp get_tenant_from_request(conn) do
    # Prioridad: 1. Header X-Tenant-ID (schema_name), 2. Subdominio
    case get_req_header(conn, "x-tenant-id") do
      [schema_name | _] -> get_tenant_by_schema_name(schema_name)
      [] -> get_tenant_from_subdomain(conn)
    end
  end

  defp get_tenant_from_subdomain(conn) do
    case conn.host |> String.split(".") |> List.first() do
      "www" -> nil
      subdomain -> Repo.get_by(Tenant, name: subdomain)
    end
  end

  defp get_tenant_by_schema_name(schema_name) do
    Repo.get_by(Tenant, schema_name: schema_name)
  end
end 