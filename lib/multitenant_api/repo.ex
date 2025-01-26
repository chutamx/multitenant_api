defmodule MultitenantApi.Repo do
  use Ecto.Repo,
    otp_app: :multitenant_api,
    adapter: Ecto.Adapters.Postgres

  @max_prefix_length 63  # Límite de PostgreSQL para nombres de schema
  @prefix_format ~r/^[a-z0-9]+$/  # Solo letras minúsculas, números y guiones bajos

  def set_tenant_prefix(prefix) when is_binary(prefix) do
    with :ok <- validate_prefix_format(prefix),
         :ok <- validate_prefix_length(prefix),
         :ok <- validate_prefix_exists(prefix) do
      Process.put(:tenant_prefix, prefix)
    end
  end

  def set_tenant_prefix(_), do: {:error, "El prefijo debe ser una cadena de texto"}

  def get_tenant_prefix do
    Process.get(:tenant_prefix)
  end

  def clear_tenant_prefix do
    Process.delete(:tenant_prefix)
  end

  def default_options(operation) do
    case {operation, get_tenant_prefix()} do
      {_, nil} -> []  # Sin prefijo para operaciones en schema público
      {:all, prefix} -> [prefix: prefix]
      {:update_all, prefix} -> [prefix: prefix]
      {:delete_all, prefix} -> [prefix: prefix]
      {_, prefix} -> [prefix: prefix]
    end
  end

  # Validaciones privadas
  defp validate_prefix_format(prefix) do
    if Regex.match?(@prefix_format, prefix) do
      :ok
    else
      {:error, "El prefijo solo puede contener letras minúsculas, números y guiones bajos"}
    end
  end

  defp validate_prefix_length(prefix) do
    if String.length(prefix) <= @max_prefix_length do
      :ok
    else
      {:error, "El prefijo no puede exceder #{@max_prefix_length} caracteres"}
    end
  end

  defp validate_prefix_exists(prefix) do
    query = "SELECT EXISTS(SELECT 1 FROM pg_namespace WHERE nspname = $1)"
    case Ecto.Adapters.SQL.query(__MODULE__, query, [prefix]) do
      {:ok, %{rows: [[true]]}} -> :ok
      {:ok, %{rows: [[false]]}} -> {:error, "El schema del tenant no existe"}
      _ -> {:error, "Error al verificar el schema del tenant"}
    end
  end
end
