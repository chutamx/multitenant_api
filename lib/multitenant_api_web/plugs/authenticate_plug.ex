defmodule MultitenantApiWeb.Plugs.AuthenticatePlug do
  import Plug.Conn
  import Phoenix.Controller

  def init(opts), do: opts

  def call(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, user} <- MultitenantApi.Auth.get_current_user(token) do
      assign(conn, :current_user, user)
    else
      _ ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "No autorizado"})
        |> halt()
    end
  end
end 