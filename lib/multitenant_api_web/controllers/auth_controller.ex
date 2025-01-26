defmodule MultitenantApiWeb.AuthController do
  use MultitenantApiWeb, :controller

  alias MultitenantApi.Guardian

  def login(conn, %{"email" => email, "password" => password}) do
    tenant_prefix = conn.assigns.current_tenant.schema_name

    case Guardian.authenticate(email, password, tenant_prefix) do
      {:ok, user, token} ->
        conn
        |> put_status(:ok)
        |> json(%{
          data: %{
            user: %{
              id: user.id,
              email: user.email
            },
            token: token
          }
        })

      {:error, :invalid_credentials} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Credenciales inválidas"})
    end
  end
end 