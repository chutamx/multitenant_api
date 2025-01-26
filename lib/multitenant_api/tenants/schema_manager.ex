defmodule MultitenantApi.Tenants.SchemaManager do
  @moduledoc """
  Módulo para manejar la creación y gestión de esquemas de base de datos para tenants.
  """

  alias MultitenantApi.Repo
  alias MultitenantApi.Tenants.Tenant
  require Logger

  @doc """
  Verifica si un esquema existe en la base de datos.
  """
  def schema_exists?(schema_name) do
    query = """
    SELECT EXISTS(
      SELECT 1 FROM pg_namespace WHERE nspname = $1
    );
    """
    case Repo.query(query, [schema_name]) do
      {:ok, %{rows: [[exists]]}} -> exists
      _ -> false
    end
  end

  @doc """
  Verifica si una tabla existe en un esquema específico.
  """
  def table_exists?(schema_name, table_name) do
    query = """
    SELECT EXISTS(
      SELECT 1 
      FROM information_schema.tables 
      WHERE table_schema = $1 
      AND table_name = $2
    );
    """
    case Repo.query(query, [schema_name, table_name]) do
      {:ok, %{rows: [[exists]]}} -> exists
      _ -> false
    end
  end

  @doc """
  Crea un nuevo esquema para un tenant.
  """
  def create_schema(schema_name) when is_binary(schema_name) do
    if schema_name =~ ~r/^[a-z0-9_]+$/ do
      Repo.transaction(fn ->
        # Eliminar el esquema si existe en ambiente de pruebas
        if Mix.env() == :test do
          drop_schema(schema_name)
        end

        # Crear el esquema
        query = "CREATE SCHEMA \"#{schema_name}\""
        case Repo.query(query, []) do
          {:ok, _} ->
            if Mix.env() == :test do
              # En pruebas, usamos TestSchema para crear las tablas
              case MultitenantApi.TestSchema.create_schema(schema_name) do
                {:ok, _} -> schema_name
                error -> Repo.rollback(error)
              end
            else
              # En otros ambientes, ejecutamos las migraciones
              try do
                path = Application.app_dir(:multitenant_api, "priv/repo/tenant_migrations")
                Ecto.Migrator.run(Repo, path, :up, [prefix: schema_name, all: true])
                schema_name
              rescue
                e ->
                  Logger.error("Error ejecutando migraciones en schema #{schema_name}: #{inspect(e)}")
                  Repo.rollback("Error ejecutando migraciones")
              end
            end
          {:error, error} -> 
            Logger.error("Error al crear schema: #{inspect(error)}")
            Repo.rollback("Error al crear schema")
        end
      end)
    else
      {:error, "Nombre de schema inválido"}
    end
  end

  @doc """
  Elimina un esquema y todos sus datos.
  """
  def drop_schema(schema_name) when is_binary(schema_name) do
    query = "DROP SCHEMA IF EXISTS \"#{schema_name}\" CASCADE"
    case Repo.query(query, []) do
      {:ok, _} -> :ok
      {:error, error} -> 
        Logger.error("Error al eliminar schema: #{inspect(error)}")
        {:error, "Error al eliminar schema"}
    end
  end

  @doc """
  Ejecuta una función dentro del contexto de un esquema específico.
  """
  def execute_in_schema(schema_name, fun) when is_binary(schema_name) and is_function(fun, 0) do
    # Guardar el search_path actual
    {:ok, %{rows: [[current_path]]}} = 
      Repo.query("SHOW search_path", [])

    try do
      # Cambiar al schema del tenant
      {:ok, _} = Repo.query("SET search_path TO \"#{schema_name}\",public", [])
      
      # Ejecutar la función
      result = fun.()
      
      {:ok, result}
    rescue
      e ->
        Logger.error("Error ejecutando en schema #{schema_name}: #{inspect(e)}")
        {:error, "Error ejecutando en schema"}
    after
      # Restaurar el search_path original
      Repo.query("SET search_path TO #{current_path}", [])
    end
  end

  def get_tenant_by_name(name) do
    Repo.get_by(Tenant, name: name)
  end
end 