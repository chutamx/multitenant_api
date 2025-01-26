defmodule MultitenantApiWeb.TenantController do
  use MultitenantApiWeb, :controller

  alias MultitenantApi.Tenants
  alias MultitenantApi.Tenants.{Tenant, SchemaManager}

  action_fallback MultitenantApiWeb.FallbackController

  def index(conn, _params) do
    tenants = Tenants.list_tenants()
    json(conn, %{data: tenants})
  end

  def create(conn, %{"tenant" => tenant_params}) do
    with {:ok, %Tenant{} = tenant} <- Tenants.create_tenant(tenant_params),
         {:ok, _} <- SchemaManager.create_schema(tenant.schema_name) do
      conn
      |> put_status(:created)
      |> json(%{data: tenant})
    else
      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      {:error, _} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "No se pudo crear el tenant"})
    end
  end

  def show(conn, %{"id" => id}) do
    case Tenants.get_tenant(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{errors: %{detail: "Not Found"}})
      tenant ->
        json(conn, %{data: tenant})
    end
  end

  def update(conn, %{"id" => id, "tenant" => tenant_params}) do
    with tenant when not is_nil(tenant) <- Tenants.get_tenant(id),
         {:ok, updated_tenant} <- Tenants.update_tenant(tenant, tenant_params) do
      json(conn, %{data: updated_tenant})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{errors: %{detail: "Not Found"}})
      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
    end
  end

  def delete(conn, %{"id" => id}) do
    with tenant when not is_nil(tenant) <- Tenants.get_tenant(id),
         {:ok, _} <- Tenants.delete_tenant(tenant) do
      send_resp(conn, :no_content, "")
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{errors: %{detail: "Not Found"}})
      {:error, _} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "No se pudo eliminar el tenant"})
    end
  end

  defp format_changeset_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end 