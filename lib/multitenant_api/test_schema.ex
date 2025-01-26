defmodule MultitenantApi.TestSchema do
  @moduledoc """
  Módulo para manejar la creación de esquemas en pruebas.
  """

  alias MultitenantApi.Repo
  require Logger

  def create_schema(schema_name) do
    # Limpiar tablas existentes si existen
    case clean_schema(schema_name) do
      :ok ->
        # Crear las tablas necesarias
        case create_tables(schema_name) do
          :ok -> {:ok, schema_name}
          error -> error
        end
      error -> error
    end
  end

  def clean_schema(schema_name) do
    tables = [
      "users_roles",
      "roles_permissions",
      "users",
      "roles",
      "permissions"
    ]

    Enum.reduce_while(tables, :ok, fn table, acc ->
      query = "DROP TABLE IF EXISTS \"#{schema_name}\".\"#{table}\" CASCADE"
      case Repo.query(query, []) do
        {:ok, _} -> {:cont, acc}
        {:error, error} ->
          Logger.error("Error al limpiar tabla #{table}: #{inspect(error)}")
          {:halt, {:error, "Error al limpiar schema"}}
      end
    end)
  end

  def create_tables(schema_name) do
    Enum.reduce_while([
      &users_table/1,
      &users_index/1,
      &roles_table/1,
      &roles_index/1,
      &permissions_table/1,
      &permissions_index/1,
      &roles_permissions_table/1,
      &users_roles_table/1
    ], :ok, fn fun, acc ->
      case fun.(schema_name) do
        {:ok, _} -> {:cont, acc}
        error -> {:halt, error}
      end
    end)
  end

  defp users_table(schema) do
    Repo.query("""
    CREATE TABLE "#{schema}".users (
      id serial primary key,
      email varchar(255) not null,
      hashed_password varchar(255) not null,
      deleted_at timestamp,
      inserted_at timestamp not null default now(),
      updated_at timestamp not null default now()
    )
    """, [])
  end

  defp users_index(schema) do
    Repo.query("""
    CREATE UNIQUE INDEX users_email_index ON "#{schema}".users (email)
    """, [])
  end

  defp roles_table(schema) do
    Repo.query("""
    CREATE TABLE "#{schema}".roles (
      id serial primary key,
      name varchar(255) not null,
      description varchar(255),
      inserted_at timestamp not null default now(),
      updated_at timestamp not null default now()
    )
    """, [])
  end

  defp roles_index(schema) do
    Repo.query("""
    CREATE UNIQUE INDEX roles_name_index ON "#{schema}".roles (name)
    """, [])
  end

  defp permissions_table(schema) do
    Repo.query("""
    CREATE TABLE "#{schema}".permissions (
      id serial primary key,
      name varchar(255) not null,
      description varchar(255),
      inserted_at timestamp not null default now(),
      updated_at timestamp not null default now()
    )
    """, [])
  end

  defp permissions_index(schema) do
    Repo.query("""
    CREATE UNIQUE INDEX permissions_name_index ON "#{schema}".permissions (name)
    """, [])
  end

  defp roles_permissions_table(schema) do
    Repo.query("""
    CREATE TABLE "#{schema}".roles_permissions (
      role_id integer references "#{schema}".roles(id) ON DELETE CASCADE,
      permission_id integer references "#{schema}".permissions(id) ON DELETE CASCADE,
      inserted_at timestamp not null default now(),
      updated_at timestamp not null default now(),
      primary key (role_id, permission_id)
    )
    """, [])
  end

  defp users_roles_table(schema) do
    Repo.query("""
    CREATE TABLE "#{schema}".users_roles (
      user_id integer references "#{schema}".users(id) ON DELETE CASCADE,
      role_id integer references "#{schema}".roles(id) ON DELETE CASCADE,
      inserted_at timestamp not null default now(),
      updated_at timestamp not null default now(),
      primary key (user_id, role_id)
    )
    """, [])
  end
end 