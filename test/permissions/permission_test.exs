defmodule MultitenantApi.PermissionTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.{Permissions, Permissions.Permission, Roles}
  alias MultitenantApi.{Repo, Tenants.SchemaManager}

  setup do
    tenant = insert(:tenant)
    # Limpiar las tablas antes de cada prueba en el orden correcto
    SchemaManager.execute_in_schema(tenant.schema_name, fn ->
      Repo.query!("TRUNCATE TABLE users_roles, roles_permissions, permissions, roles, users CASCADE")
    end)
    {:ok, tenant: tenant}
  end

  describe "permission validations" do
    test "valid permission attributes", %{tenant: _tenant} do
      attrs = %{name: "create_users", description: "Can create users"}
      changeset = Permission.changeset(%Permission{}, attrs)

      assert changeset.valid?
      assert get_change(changeset, :name) == "create_users"
      assert get_change(changeset, :description) == "Can create users"
    end

    test "name is required", %{tenant: _tenant} do
      changeset = Permission.changeset(%Permission{}, %{description: "Some permission"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).name
    end

    test "name must be unique within tenant", %{tenant: tenant} do
      # Crear primer permiso
      {:ok, _permission} = Permissions.create_permission(
        %{name: "create_users", description: "Can create users"},
        tenant.schema_name
      )

      # Intentar crear segundo permiso con el mismo nombre
      {:error, changeset} = Permissions.create_permission(
        %{name: "create_users", description: "Another description"},
        tenant.schema_name
      )

      assert "has already been taken" in errors_on(changeset).name
    end

    test "same permission name can exist in different tenants" do
      tenant1 = insert(:tenant)
      tenant2 = insert(:tenant)
      attrs = %{name: "create_users", description: "Can create users"}

      {:ok, _permission1} = Repo.insert(Permission.changeset(%Permission{}, attrs), prefix: tenant1.schema_name)
      {:ok, permission2} = Repo.insert(Permission.changeset(%Permission{}, attrs), prefix: tenant2.schema_name)

      assert permission2.name == "create_users"
    end
  end

  describe "permission CRUD operations" do
    test "create_permission with valid attributes", %{tenant: tenant} do
      attrs = %{name: "create_users", description: "Can create users"}
      {:ok, permission} = Permissions.create_permission(attrs, tenant.schema_name)

      assert permission.name == "create_users"
      assert permission.description == "Can create users"
    end

    test "list_permissions returns all permissions for a tenant", %{tenant: tenant} do
      {:ok, permission1} = Permissions.create_permission(%{name: "create_users"}, tenant.schema_name)
      {:ok, permission2} = Permissions.create_permission(%{name: "delete_users"}, tenant.schema_name)

      permissions = Permissions.list_permissions(tenant.schema_name)
      assert length(permissions) == 2
      assert Enum.map(permissions, & &1.id) |> Enum.sort() == [permission1.id, permission2.id] |> Enum.sort()
    end

    test "get_permission! returns permission with given id", %{tenant: tenant} do
      {:ok, permission} = Permissions.create_permission(%{name: "create_users"}, tenant.schema_name)
      assert Permissions.get_permission!(permission.id, tenant.schema_name).id == permission.id
    end

    test "update_permission with valid data updates the permission", %{tenant: tenant} do
      {:ok, permission} = Permissions.create_permission(%{name: "create_users"}, tenant.schema_name)
      update_attrs = %{name: "manage_users", description: "Updated description"}

      {:ok, updated_permission} = Permissions.update_permission(permission, update_attrs, tenant.schema_name)
      assert updated_permission.name == "manage_users"
      assert updated_permission.description == "Updated description"
    end

    test "delete_permission removes the permission", %{tenant: tenant} do
      {:ok, permission} = Permissions.create_permission(%{name: "create_users"}, tenant.schema_name)
      {:ok, _} = Permissions.delete_permission(permission, tenant.schema_name)

      assert_raise Ecto.NoResultsError, fn ->
        Permissions.get_permission!(permission.id, tenant.schema_name)
      end
    end
  end

  describe "role permissions" do
    setup %{tenant: tenant} do
      {:ok, role} = Roles.create_role(%{name: "test_admin"}, tenant)
      {:ok, permission} = Permissions.create_permission(%{name: "test_create_users"}, tenant.schema_name)
      
      {:ok, role: role, permission: permission}
    end

    test "grant_permission adds permission to role", %{tenant: tenant, role: role, permission: permission} do
      {:ok, updated_role} = Permissions.grant_permission(role, permission, tenant.schema_name)
      
      assert Enum.any?(updated_role.permissions, fn p -> p.id == permission.id end)
    end

    test "revoke_permission removes permission from role", %{tenant: tenant, role: role, permission: permission} do
      {:ok, role_with_permission} = Permissions.grant_permission(role, permission, tenant.schema_name)
      {:ok, updated_role} = Permissions.revoke_permission(role_with_permission, permission, tenant.schema_name)
      
      refute Enum.any?(updated_role.permissions, fn p -> p.id == permission.id end)
    end

    test "has_permission? checks if role has permission", %{tenant: tenant, role: role, permission: permission} do
      refute Permissions.has_permission?(role, permission, tenant.schema_name)
      
      {:ok, role_with_permission} = Permissions.grant_permission(role, permission, tenant.schema_name)
      assert Permissions.has_permission?(role_with_permission, permission, tenant.schema_name)
    end

    test "get_role_permissions returns all permissions for a role", %{tenant: tenant, role: role} do
      {:ok, permission1} = Permissions.create_permission(%{name: "test_create_users_2"}, tenant.schema_name)
      {:ok, permission2} = Permissions.create_permission(%{name: "test_delete_users"}, tenant.schema_name)
      
      {:ok, role} = Permissions.grant_permission(role, permission1, tenant.schema_name)
      {:ok, role} = Permissions.grant_permission(role, permission2, tenant.schema_name)
      
      permissions = Permissions.get_role_permissions(role, tenant.schema_name)
      assert length(permissions) == 2
      assert Enum.map(permissions, & &1.id) |> Enum.sort() == [permission1.id, permission2.id] |> Enum.sort()
    end

    test "user has permission through role", %{tenant: tenant} do
      # Crear usuario, rol y permiso
      {:ok, user} = Repo.insert(
        MultitenantApi.Users.User.changeset(
          %MultitenantApi.Users.User{},
          %{email: "test@example.com", hashed_password: "hashedpass123"}
        ),
        prefix: tenant.schema_name
      )
      
      {:ok, role} = Roles.create_role(%{name: "test_admin_2"}, tenant)
      {:ok, permission} = Permissions.create_permission(%{name: "test_create_users_3"}, tenant.schema_name)
      
      # Asignar permiso al rol
      {:ok, role} = Permissions.grant_permission(role, permission, tenant.schema_name)
      
      # Asignar rol al usuario
      {:ok, user} = Roles.assign_role(user, role, tenant)
      
      # Verificar que el usuario tiene el permiso a través del rol
      assert Permissions.user_has_permission?(user, permission, tenant.schema_name)
    end
  end
end 