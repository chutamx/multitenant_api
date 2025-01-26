defmodule MultitenantApi.DataCase do
  @moduledoc """
  This module defines the setup for tests requiring
  access to the application's data layer.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      alias MultitenantApi.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import MultitenantApi.DataCase
    end
  end

  setup tags do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(MultitenantApi.Repo, shared: not tags[:async])

    on_exit(fn ->
      :ok = Ecto.Adapters.SQL.Sandbox.stop_owner(pid)
    end)

    :ok
  end

  @doc """
  A helper that transforms changeset errors into a map of messages.
  """
  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Regex.replace(~r"%{(\w+)}", message, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end

  @doc """
  Helper para ejecutar código en un esquema específico.
  """
  def in_tenant_schema(schema_name, fun) when is_binary(schema_name) do
    Ecto.Adapters.SQL.Sandbox.allow(MultitenantApi.Repo, self(), Process.whereis(MultitenantApi.Repo))
    
    # Guardar el search_path actual
    {:ok, %{rows: [[current_path]]}} = 
      MultitenantApi.Repo.query("SHOW search_path", [])

    try do
      # Cambiar al schema del tenant
      {:ok, _} = MultitenantApi.Repo.query("SET search_path TO \"#{schema_name}\",public", [])
      
      # Ejecutar la función
      fun.()
    after
      # Restaurar el search_path original
      MultitenantApi.Repo.query("SET search_path TO #{current_path}", [])
    end
  end
end