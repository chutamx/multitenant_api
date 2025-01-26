defmodule MultitenantApiWeb.TenantJSON do
  alias MultitenantApi.Tenants.Tenant

  @doc """
  Renders a list of tenants.
  """
  def index(%{tenants: tenants}) do
    %{data: for(tenant <- tenants, do: data(tenant))}
  end

  @doc """
  Renders a single tenant.
  """
  def show(%{tenant: tenant}) do
    %{data: data(tenant)}
  end

  @doc """
  Renders error messages.
  """
  def error(%{changeset: changeset}) do
    # When passed a changeset, translate errors to a map
    %{errors: translate_errors(changeset)}
  end

  def error(%{message: message}) do
    %{errors: %{detail: message}}
  end

  defp data(%Tenant{} = tenant) do
    %{
      id: tenant.id,
      name: tenant.name,
      schema_name: tenant.schema_name
    }
  end

  defp translate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, &translate_error/1)
  end

  defp translate_error({msg, opts}) do
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end
end 