defmodule MultitenantApi.Tenants do
  @moduledoc """
  The Tenants context.
  """

  import Ecto.Query, warn: false
  alias MultitenantApi.Repo
  alias MultitenantApi.Tenants.{Tenant, SchemaManager}
  require Logger

  @doc """
  Returns the list of tenants.
  """
  def list_tenants do
    Repo.all(Tenant)
  end

  @doc """
  Gets a single tenant.
  Returns nil if the tenant does not exist.
  """
  def get_tenant(id) do
    Repo.get(Tenant, id)
  end

  @doc """
  Gets a single tenant.
  Raises `Ecto.NoResultsError` if the tenant does not exist.
  """
  def get_tenant!(id) do
    case get_tenant(id) do
      nil -> raise Ecto.NoResultsError, queryable: Tenant
      tenant -> tenant
    end
  end

  @doc """
  Creates a tenant and its corresponding schema.
  """
  def create_tenant(attrs \\ %{}) do
    # Primero crear el tenant en una transacción
    with {:ok, tenant} <- Repo.transaction(fn ->
           case do_create_tenant(attrs) do
             {:ok, tenant} -> tenant
             {:error, changeset} -> Repo.rollback(changeset)
           end
         end),
         # Luego crear el schema y las tablas fuera de la transacción
         {:ok, _schema} <- create_tenant_schema(tenant) do
      {:ok, tenant}
    else
      {:error, error} -> {:error, error}
    end
  end

  defp do_create_tenant(attrs) do
    %Tenant{}
    |> Tenant.changeset(attrs)
    |> Repo.insert()
  end

  defp create_tenant_schema(%Tenant{} = tenant) do
    SchemaManager.create_schema(tenant.schema_name)
  end

  @doc """
  Updates a tenant.
  """
  def update_tenant(%Tenant{} = tenant, attrs) do
    tenant
    |> Tenant.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a tenant.
  """
  def delete_tenant(%Tenant{} = tenant) do
    # Primero eliminar el esquema
    case SchemaManager.drop_schema(tenant.schema_name) do
      :ok ->
        # Luego eliminar el registro del tenant
        Repo.delete(tenant)
      error ->
        error
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking tenant changes.
  """
  def change_tenant(%Tenant{} = tenant, attrs \\ %{}) do
    Tenant.changeset(tenant, attrs)
  end
end 