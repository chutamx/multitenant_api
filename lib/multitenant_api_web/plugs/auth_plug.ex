defmodule MultitenantApiWeb.Plugs.AuthPlug do
  use Guardian.Plug.Pipeline,
    otp_app: :multitenant_api,
    module: MultitenantApi.Guardian,
    error_handler: MultitenantApiWeb.Plugs.AuthErrorHandler

  plug Guardian.Plug.VerifyHeader, scheme: "Bearer"
  plug Guardian.Plug.EnsureAuthenticated
  plug Guardian.Plug.LoadResource
end 