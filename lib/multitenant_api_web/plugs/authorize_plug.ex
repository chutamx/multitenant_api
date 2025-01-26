defmodule MultitenantApiWeb.Plugs.AuthorizePlug do
  import Plug.Conn
  import Phoenix.Controller

  alias MultitenantApi.{Guardian, Auth.Permissions}

  def init(permission), do: permission

  def call(conn, required_permission) do
    with user when not is_nil(user) <- Guardian.Plug.current_resource(conn),
         tenant when not is_nil(tenant) <- conn.assigns[:current_tenant],
         true <- has_permission?(user, required_permission, tenant.schema_name) do
      {:ok, conn}
    else
      nil ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "No autorizado"})
        |> halt()
      false ->
        conn
        |> put_status(:forbidden)
        |> json(%{error: "No tienes permiso para realizar esta acción"})
        |> halt()
    end
  end

  # Función de ayuda para usar en controladores
  def require_permission(conn, permission) do
    call(conn, permission)
  end

  defp has_permission?(user, required_permission, tenant_prefix) do
    case Permissions.has_permission?(user.id, required_permission, tenant_prefix) do
      {:ok, true} -> true
      _ -> false
    end
  rescue
    _ -> false
  end
end 