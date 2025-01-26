defmodule MultitenantApiWeb.PermissionController do
  use MultitenantApiWeb, :controller

  alias MultitenantApi.Permissions
  alias MultitenantApiWeb.Plugs.AuthorizePlug

  def index(conn, _params) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:permissions") do
      permissions = Permissions.list_permissions(conn.assigns.current_tenant.schema_name)
      json(conn, %{data: permissions})
    end
  end

  def create(conn, %{"permission" => permission_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:permissions"),
         {:ok, permission} <- Permissions.create_permission(permission_params, conn.assigns.current_tenant.schema_name) do
      conn
      |> put_status(:created)
      |> json(%{data: permission})
    else
      {:error, changeset = %Ecto.Changeset{}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      error ->
        error
    end
  end

  def show(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:permissions"),
         permission when not is_nil(permission) <- Permissions.get_permission!(id, conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: permission})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Permiso no encontrado"})
      _ -> conn
    end
  end

  def update(conn, %{"id" => id, "permission" => permission_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:permissions"),
         permission when not is_nil(permission) <- Permissions.get_permission!(id, conn.assigns.current_tenant.schema_name),
         {:ok, updated_permission} <- Permissions.update_permission(permission, permission_params, conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: updated_permission})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Permiso no encontrado"})
      {:error, changeset = %Ecto.Changeset{}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      _ -> conn
    end
  end

  def delete(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "delete:permissions"),
         permission when not is_nil(permission) <- Permissions.get_permission!(id, conn.assigns.current_tenant.schema_name),
         {:ok, _deleted} <- Permissions.delete_permission(permission, conn.assigns.current_tenant.schema_name) do
      send_resp(conn, :no_content, "")
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Permiso no encontrado"})
      {:error, _reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "No se pudo eliminar el permiso"})
      _ -> conn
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