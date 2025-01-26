defmodule MultitenantApiWeb.ApiTest do
  use MultitenantApiWeb.ConnCase
  alias MultitenantApi.{Auth, Roles, Permissions, Users}

  @endpoint MultitenantApiWeb.Endpoint
  @router MultitenantApiWeb.Router

  setup %{conn: conn} do
    tenant_name = "API Test Tenant #{:rand.uniform(5000)}"
    schema_name = "api_test_tenant_#{:rand.uniform(5000)}"
    
    {:ok, tenant} = MultitenantApi.Tenants.create_tenant(%{
      name: tenant_name,
      schema_name: schema_name
    })

    {:ok, _} = MultitenantApi.Tenants.SchemaManager.create_schema(tenant.schema_name)

    # Crear usuario y asignar rol
    user_params = %{
      email: "test#{tenant.id}@example.com",
      password: "password123"
    }

    {:ok, user} = Users.create_user(tenant.schema_name, user_params)
    {:ok, role} = Roles.create_role(%{name: "admin_#{tenant.id}"}, tenant.schema_name)
    {:ok, _} = Roles.assign_role(user, role, tenant.schema_name)

    # Crear permisos básicos
    permissions = [
      "read:users", "write:users", "delete:users",
      "read:roles", "write:roles", "delete:roles",
      "read:permissions", "write:permissions"
    ]

    created_permissions = Enum.map(permissions, fn name ->
      {:ok, permission} = Permissions.create_permission(%{name: name}, tenant.schema_name)
      {:ok, _} = Roles.assign_permission(role.id, permission.id, tenant.schema_name)
      permission
    end)

    # Generar token
    {:ok, token, _} = Auth.generate_token(user, tenant)

    conn = 
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("x-tenant-id", tenant.schema_name)

    authed_conn = put_req_header(conn, "authorization", "Bearer #{token}")

    {:ok, conn: conn, authed_conn: authed_conn, tenant: tenant, user: user, role: role, permissions: created_permissions, password: "password123"}
  end

  describe "authentication endpoints" do
    test "POST /api/auth/login returns token with valid credentials", %{conn: conn, tenant: tenant} do
      user_params = %{email: "test@example.com", password: "password123"}
      {:ok, _user} = Users.create_user(tenant.schema_name, user_params)
      
      conn = post(conn, ~p"/api/auth/login", %{
        email: user_params.email,
        password: user_params.password
      })

      assert %{"data" => %{"token" => token}} = json_response(conn, 200)
      assert is_binary(token)
    end

    test "POST /api/auth/login returns error with invalid credentials", %{conn: conn} do
      conn = post(conn, ~p"/api/auth/login", %{
        email: "wrong@email.com",
        password: "wrongpassword"
      })

      assert json_response(conn, 401)["error"] == "Credenciales inválidas"
    end

    test "Protected routes require authentication", %{conn: conn} do
      conn = get(conn, ~p"/api/users")
      assert json_response(conn, 401)["error"] == "No autorizado"
    end
  end

  describe "user endpoints" do
    test "POST /api/users creates user", %{authed_conn: conn} do
      user_params = %{
        email: "newuser@example.com",
        password: "password123"
      }

      conn = post(conn, ~p"/api/users", user: user_params)
      assert json_response(conn, 201)["data"]["email"] == user_params.email
    end

    test "GET /api/users lists all users", %{authed_conn: conn} do
      conn = get(conn, ~p"/api/users")
      assert json_response(conn, 200)["data"] |> length() > 0
    end

    test "PUT /api/users/:id updates user", %{authed_conn: conn, user: {:ok, user}} do
      conn = put(conn, ~p"/api/users/#{user.id}", user: %{email: "updated@example.com"})
      assert json_response(conn, 200)["data"]["email"] == "updated@example.com"
    end

    test "DELETE /api/users/:id soft deletes user", %{authed_conn: conn, tenant: tenant} do
      user_params = %{email: "delete@example.com", password: "password123"}
      {:ok, created_user} = Users.create_user(tenant.schema_name, user_params)
      {:ok, user} = created_user
      conn = delete(conn, ~p"/api/users/#{user.id}")
      assert response(conn, 204)
    end
  end

  describe "role endpoints" do
    test "POST /api/roles creates role", %{authed_conn: conn} do
      role_params = %{
        name: "test_role_#{:rand.uniform(5000)}",
        description: "Test role description"
      }

      conn = post(conn, ~p"/api/roles", role: role_params)
      assert json_response(conn, 201)["data"]["name"] == role_params.name
    end

    test "POST /api/roles/:id/permissions assigns permission to role", %{authed_conn: conn, role: role, tenant: tenant} do
      {:ok, permission} = Permissions.create_permission(%{name: "test:permission"}, tenant.schema_name)
      
      conn = post(conn, ~p"/api/roles/#{role.id}/permissions/#{permission.id}")
      assert response(conn, 204)
    end

    test "DELETE /api/roles/:id/permissions removes permission from role", %{authed_conn: conn, role: role, tenant: tenant} do
      {:ok, permission} = Permissions.create_permission(%{name: "test:permission"}, tenant.schema_name)
      {:ok, _} = Roles.assign_permission(role.id, permission.id, tenant.schema_name)
      
      conn = delete(conn, ~p"/api/roles/#{role.id}/permissions/#{permission.id}")
      assert response(conn, 204)
    end

    test "GET /api/roles/:id/permissions lists role permissions", %{authed_conn: conn, role: role} do
      conn = get(conn, ~p"/api/roles/#{role.id}/permissions")
      assert json_response(conn, 200)["data"] |> length() > 0
    end
  end

  describe "permission endpoints" do
    test "POST /api/permissions creates permission", %{authed_conn: conn} do
      permission_params = %{
        name: "test_permission_#{:rand.uniform(5000)}",
        description: "Test permission description"
      }

      conn = post(conn, ~p"/api/permissions", permission: permission_params)
      assert json_response(conn, 201)["data"]["name"] == permission_params.name
    end
  end

  describe "authorization" do
    test "endpoints require appropriate permissions", %{conn: conn, tenant: tenant} do
      user_params = %{email: "no_perms@example.com", password: "password123"}
      {:ok, user} = Users.create_user(tenant.schema_name, user_params)
      {:ok, token, _} = Auth.generate_token(user, tenant)

      conn = 
        conn
        |> put_req_header("authorization", "Bearer #{token}")

      conn = get(conn, ~p"/api/users")
      assert json_response(conn, 403)["error"] == "No tienes permiso para realizar esta acción"
    end

    test "user can access endpoints with appropriate permissions", %{authed_conn: conn} do
      conn = get(conn, ~p"/api/users")
      assert json_response(conn, 200)["data"] |> length() > 0
    end
  end
end 