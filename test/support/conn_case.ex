defmodule MultitenantApiWeb.ConnCase do
  @moduledoc """
  This module defines the test case to be used by
  tests that require setting up a connection.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      # Import conveniences for testing with connections
      import Plug.Conn
      import Phoenix.ConnTest
      import MultitenantApiWeb.ConnCase

      # Import route helpers
      import Phoenix.VerifiedRoutes
      alias MultitenantApiWeb.Router.Helpers, as: Routes

      # The default endpoint for testing
      @endpoint MultitenantApiWeb.Endpoint
    end
  end

  setup tags do
    # Iniciar el sandbox con modo manual
    :ok = Ecto.Adapters.SQL.Sandbox.checkout(MultitenantApi.Repo)

    unless tags[:async] do
      Ecto.Adapters.SQL.Sandbox.mode(MultitenantApi.Repo, {:shared, self()})
    end

    # Asegurarse de que la conexión se cierre después de cada prueba
    on_exit(fn ->
      Ecto.Adapters.SQL.Sandbox.checkin(MultitenantApi.Repo)
    end)

    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end 