defmodule MultitenantApiWeb.RoleController do
  use MultitenantApiWeb, :controller

  alias MultitenantApi.Roles
  alias MultitenantApiWeb.Plugs.AuthorizePlug

  def index(conn, _params) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:roles"),
         roles <- Roles.list_roles(conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: roles})
    end
  end

  def create(conn, %{"role" => role_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:roles"),
         {:ok, role} <- Roles.create_role(role_params, conn.assigns.current_tenant.schema_name) do
      conn
      |> put_status(:created)
      |> json(%{data: role})
    end
  end

  def show(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:roles"),
         role when not is_nil(role) <- Roles.get_role!(id, conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: role})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol no encontrado"})
      error -> error
    end
  end

  def update(conn, %{"id" => id, "role" => role_params}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:roles"),
         role when not is_nil(role) <- Roles.get_role!(id, conn.assigns.current_tenant.schema_name),
         {:ok, updated_role} <- Roles.update_role(role, role_params, conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: updated_role})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol no encontrado"})
      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: format_changeset_errors(changeset)})
      error -> error
    end
  end

  def delete(conn, %{"id" => id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "delete:roles"),
         role when not is_nil(role) <- Roles.get_role!(id, conn.assigns.current_tenant.schema_name),
         {:ok, _deleted} <- Roles.delete_role(role, conn.assigns.current_tenant.schema_name) do
      send_resp(conn, :no_content, "")
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol no encontrado"})
      {:error, _reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "No se pudo eliminar el rol"})
      error -> error
    end
  end

  def assign_permission(conn, %{"role_id" => role_id, "permission_id" => permission_id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:roles"),
         {:ok, _} <- Roles.assign_permission(role_id, permission_id, conn.assigns.current_tenant.schema_name) do
      send_resp(conn, :no_content, "")
    else
      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol o permiso no encontrado"})
      {:error, _reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "No se pudo asignar el permiso"})
      error -> error
    end
  end

  def remove_permission(conn, %{"role_id" => role_id, "permission_id" => permission_id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "write:roles"),
         role when not is_nil(role) <- Roles.get_role!(role_id, conn.assigns.current_tenant.schema_name),
         {1, nil} <- Roles.remove_permission(role_id, permission_id, conn.assigns.current_tenant.schema_name) do
      send_resp(conn, :no_content, "")
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol no encontrado"})
      {0, nil} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Permiso no encontrado"})
      error -> error
    end
  end

  def list_permissions(conn, %{"role_id" => role_id}) do
    with {:ok, conn} <- AuthorizePlug.require_permission(conn, "read:roles"),
         role when not is_nil(role) <- Roles.get_role!(role_id, conn.assigns.current_tenant.schema_name),
         permissions <- Roles.list_role_permissions(role_id, conn.assigns.current_tenant.schema_name) do
      json(conn, %{data: permissions})
    else
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Rol no encontrado"})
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