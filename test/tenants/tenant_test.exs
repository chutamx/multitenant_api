defmodule MultitenantApi.TenantTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.{Tenants, Tenants.Tenant}

  describe "tenant validations" do
    test "valid tenant attributes" do
      attrs = %{name: "Test Tenant", schema_name: "test_tenant"}
      changeset = Tenant.changeset(%Tenant{}, attrs)

      assert changeset.valid?
      assert get_change(changeset, :name) == "Test Tenant"
      assert get_change(changeset, :schema_name) == "test_tenant"
    end

    test "name is required" do
      changeset = Tenant.changeset(%Tenant{}, %{schema_name: "test_tenant"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).name
    end

    test "schema_name is required" do
      changeset = Tenant.changeset(%Tenant{}, %{name: "Test Tenant"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).schema_name
    end

    test "schema_name format must be valid" do
      attrs = %{name: "Test Tenant", schema_name: "Invalid Schema"}
      changeset = Tenant.changeset(%Tenant{}, attrs)
      refute changeset.valid?
      assert "must contain only lowercase letters, numbers, and underscores" in errors_on(changeset).schema_name
    end

    test "name must be unique" do
      # Crear primer tenant
      {:ok, _tenant} = Tenants.create_tenant(%{name: "Test Tenant", schema_name: "test_tenant1"})

      # Intentar crear segundo tenant con mismo nombre
      {:error, changeset} = Tenants.create_tenant(%{name: "Test Tenant", schema_name: "test_tenant2"})

      assert "has already been taken" in errors_on(changeset).name
    end

    test "schema_name must be unique" do
      # Crear primer tenant
      {:ok, _tenant} = Tenants.create_tenant(%{name: "Test Tenant 1", schema_name: "test_tenant"})

      # Intentar crear segundo tenant con mismo schema_name
      {:error, changeset} = Tenants.create_tenant(%{name: "Test Tenant 2", schema_name: "test_tenant"})

      assert "has already been taken" in errors_on(changeset).schema_name
    end
  end

  describe "tenant CRUD operations" do
    test "create_tenant with valid attributes creates tenant and schema" do
      attrs = %{name: "Test Tenant", schema_name: "test_tenant"}
      {:ok, tenant} = Tenants.create_tenant(attrs)

      assert tenant.name == "Test Tenant"
      assert tenant.schema_name == "test_tenant"
      # Verificar que el schema existe
      assert Tenants.SchemaManager.schema_exists?(tenant.schema_name)
      # Verificar que las tablas existen
      assert Tenants.SchemaManager.table_exists?(tenant.schema_name, "users")
      assert Tenants.SchemaManager.table_exists?(tenant.schema_name, "roles")
      assert Tenants.SchemaManager.table_exists?(tenant.schema_name, "permissions")
    end

    test "list_tenants returns all tenants" do
      tenant1 = insert(:tenant)
      tenant2 = insert(:tenant)
      tenants = Tenants.list_tenants()

      assert length(tenants) == 2
      assert Enum.map(tenants, & &1.id) |> Enum.sort() == [tenant1.id, tenant2.id] |> Enum.sort()
    end

    test "get_tenant! returns tenant with given id" do
      tenant = insert(:tenant)
      assert Tenants.get_tenant!(tenant.id).id == tenant.id
    end

    test "update_tenant with valid data updates the tenant" do
      tenant = insert(:tenant)
      update_attrs = %{name: "Updated Name"}

      {:ok, updated_tenant} = Tenants.update_tenant(tenant, update_attrs)
      assert updated_tenant.name == "Updated Name"
      assert updated_tenant.schema_name == tenant.schema_name # schema_name no debe cambiar
    end

    test "delete_tenant removes the tenant and its schema" do
      tenant = insert(:tenant)
      schema_name = tenant.schema_name

      {:ok, _} = Tenants.delete_tenant(tenant)

      assert_raise Ecto.NoResultsError, fn ->
        Tenants.get_tenant!(tenant.id)
      end

      refute Tenants.SchemaManager.schema_exists?(schema_name)
    end
  end

  describe "tenant schema isolation" do
    test "schema isolation data is isolated between tenants" do
      # Crear dos tenants
      tenant1 = insert(:tenant)
      tenant2 = insert(:tenant)

      # Crear un usuario en el primer tenant
      {:ok, user1} = Repo.insert(
        %MultitenantApi.Users.User{
          email: "test@example.com",
          hashed_password: "password123"
        },
        prefix: tenant1.schema_name
      )

      # Verificar que el usuario existe en el primer tenant
      assert Repo.get(MultitenantApi.Users.User, user1.id, prefix: tenant1.schema_name)

      # Verificar que el usuario NO existe en el segundo tenant
      assert is_nil(Repo.get(MultitenantApi.Users.User, user1.id, prefix: tenant2.schema_name))
    end
  end
end 