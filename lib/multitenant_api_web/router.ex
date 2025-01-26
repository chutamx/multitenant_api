defmodule MultitenantApiWeb.Router do
  use MultitenantApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :tenant do
    plug MultitenantApiWeb.Plugs.TenantPlug
  end

  pipeline :auth do
    plug MultitenantApiWeb.Plugs.AuthPlug
  end

  # Rutas públicas (sin tenant)
  scope "/api", MultitenantApiWeb do
    pipe_through :api

    resources "/tenants", TenantController, only: [:index, :create, :show]
  end

  # Rutas que requieren tenant pero no autenticación
  scope "/api", MultitenantApiWeb do
    pipe_through [:api, :tenant]

    post "/auth/login", AuthController, :login
  end

  # Rutas que requieren autenticación y tenant
  scope "/api", MultitenantApiWeb do
    pipe_through [:api, :auth, :tenant]

    resources "/users", UserController
    
    resources "/roles", RoleController do
      get "/permissions", RoleController, :list_permissions
      post "/permissions/:permission_id", RoleController, :assign_permission
      delete "/permissions/:permission_id", RoleController, :remove_permission
    end
    
    resources "/permissions", PermissionController
  end
end
