defmodule MultitenantApiWeb.TenantControllerTest do
  use MultitenantApiWeb.ConnCase
  import MultitenantApi.Factory

  describe "tenant endpoints" do
    test "GET /api/tenants lists all tenants", %{conn: conn} do
      # Crear algunos tenants de prueba
      _tenant1 = insert(:tenant)
      _tenant2 = insert(:tenant)

      # Hacer la petición GET
      conn = get(conn, Routes.tenant_path(conn, :index))
      
      # Verificar respuesta
      assert json_response(conn, 200)["data"] |> length() == 2
      
      # Verificar estructura de la respuesta
      [first_tenant | _] = json_response(conn, 200)["data"]
      assert first_tenant["name"]
      assert first_tenant["schema_name"]
    end

    test "POST /api/tenants creates tenant with valid data", %{conn: conn} do
      tenant_params = %{
        name: "New Tenant",
        schema_name: "new_tenant"
      }

      conn = post(conn, Routes.tenant_path(conn, :create), tenant: tenant_params)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      # Verificar que el tenant fue creado
      conn = get(conn, Routes.tenant_path(conn, :show, id))
      assert json_response(conn, 200)["data"]["name"] == "New Tenant"
      assert json_response(conn, 200)["data"]["schema_name"] == "new_tenant"
    end

    test "POST /api/tenants does not create tenant with invalid data", %{conn: conn} do
      # Intentar crear con datos inválidos
      conn = post(conn, Routes.tenant_path(conn, :create), tenant: %{
        name: "a",  # muy corto
        schema_name: "invalid@schema"  # caracteres inválidos
      })

      assert json_response(conn, 422)["errors"] != %{}
      assert "should be at least 3 character(s)" in json_response(conn, 422)["errors"]["name"]
      assert "must contain only lowercase letters, numbers, and underscores" in json_response(conn, 422)["errors"]["schema_name"]
    end

    test "POST /api/tenants does not create tenant with duplicate name", %{conn: conn} do
      # Crear primer tenant
      existing = insert(:tenant, name: "Existing Tenant")

      # Intentar crear otro con el mismo nombre
      conn = post(conn, Routes.tenant_path(conn, :create), tenant: %{
        name: existing.name,
        schema_name: "different_schema"
      })

      assert json_response(conn, 422)["errors"]["name"] == ["has already been taken"]
    end

    test "GET /api/tenants/:id returns tenant", %{conn: conn} do
      tenant = insert(:tenant)
      conn = get(conn, Routes.tenant_path(conn, :show, tenant.id))

      assert json_response(conn, 200)["data"]["id"] == tenant.id
      assert json_response(conn, 200)["data"]["name"] == tenant.name
      assert json_response(conn, 200)["data"]["schema_name"] == tenant.schema_name
    end

    test "GET /api/tenants/:id returns 404 for non-existent tenant", %{conn: conn} do
      conn = get(conn, Routes.tenant_path(conn, :show, 999999))
      assert json_response(conn, 404)["errors"]["detail"] == "Not Found"
    end
  end
end 