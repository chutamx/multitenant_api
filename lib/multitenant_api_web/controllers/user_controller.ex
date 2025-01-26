defmodule MultitenantApiWeb.UserController do
  use MultitenantApiWeb, :controller

  alias MultitenantApi.Users
  alias MultitenantApiWeb.Plugs.AuthorizePlug

  def index(conn, _params) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:users") do
      {:ok, users} = Users.list_users(conn.assigns.current_tenant.schema_name)
      json(conn, %{data: users})
    end
  end

  def create(conn, %{"user" => user_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:users"),
         {:ok, created_user} <- Users.create_user(conn.assigns.current_tenant.schema_name, user_params) do
      {:ok, user} = created_user
      user = Map.drop(user, [:password])
      conn
      |> put_status(:created)
      |> json(%{data: user})
    else
      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      _ ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Error al crear el usuario"})
    end
  end

  def show(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:users"),
         {:ok, user} when not is_nil(user) <- Users.get_user!(conn.assigns.current_tenant.schema_name, id) do
      user = Map.drop(user, [:password])
      json(conn, %{data: user})
    else
      {:ok, nil} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Usuario no encontrado"})
      error -> error
    end
  end

  def update(conn, %{"id" => id, "user" => user_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:users"),
         schema_name <- conn.assigns.current_tenant.schema_name,
         {:ok, user} when not is_nil(user) <- Users.get_user!(schema_name, id),
         {:ok, updated_user} <- Users.update_user(schema_name, user, user_params) do
      {:ok, updated_user} = updated_user
      updated_user = Map.drop(updated_user, [:password])
      json(conn, %{data: updated_user})
    else
      {:ok, nil} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Usuario no encontrado"})
      {:error, %Ecto.Changeset{} = changeset} when is_struct(changeset, Ecto.Changeset) ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      error -> error
    end
  end

  def delete(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "delete:users"),
         schema_name <- conn.assigns.current_tenant.schema_name,
         {:ok, user} when not is_nil(user) <- Users.get_user!(schema_name, id),
         {:ok, _deleted} <- Users.delete_user(schema_name, user) do
      send_resp(conn, :no_content, "")
    else
      {:ok, nil} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Usuario no encontrado"})
      {:error, %Ecto.Changeset{} = changeset} when is_struct(changeset, Ecto.Changeset) ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      error -> error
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