defmodule MultitenantApi.RoleTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.{Roles, Roles.Role, Users.User}

  setup do
    tenant = insert(:tenant)
    {:ok, tenant: tenant}
  end

  describe "role validations" do
    test "valid role attributes", %{tenant: _tenant} do
      attrs = %{name: "admin", description: "Administrator role"}
      changeset = Role.changeset(%Role{}, attrs)

      assert changeset.valid?
      assert get_change(changeset, :name) == "admin"
      assert get_change(changeset, :description) == "Administrator role"
    end

    test "name is required", %{tenant: _tenant} do
      changeset = Role.changeset(%Role{}, %{description: "Some role"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).name
    end

    test "name must be unique within tenant", %{tenant: tenant} do
      attrs = %{name: "admin", description: "Administrator role"}
      {:ok, _role} = Roles.create_role(attrs, tenant)

      # Intentar crear segundo rol con mismo nombre
      assert {:error, changeset} = Roles.create_role(attrs, tenant)
      assert "has already been taken" in errors_on(changeset).name
    end

    test "same role name can exist in different tenants" do
      tenant1 = insert(:tenant)
      tenant2 = insert(:tenant)
      attrs = %{name: "admin", description: "Administrator role"}

      {:ok, _role1} = Repo.insert(Role.changeset(%Role{}, attrs), prefix: tenant1.schema_name)
      {:ok, role2} = Repo.insert(Role.changeset(%Role{}, attrs), prefix: tenant2.schema_name)

      assert role2.name == "admin"
    end
  end

  describe "role CRUD operations" do
    test "create_role with valid attributes", %{tenant: tenant} do
      attrs = %{name: "admin", description: "Administrator role"}
      {:ok, role} = Roles.create_role(attrs, tenant)

      assert role.name == "admin"
      assert role.description == "Administrator role"

      # Verificar que se guardó en el schema correcto
      db_role = Repo.get!(Role, role.id, prefix: tenant.schema_name)
      assert db_role.name == "admin"
    end

    test "list_roles returns all roles for a tenant", %{tenant: tenant} do
      # Crear roles en el tenant actual
      {:ok, role1} = Roles.create_role(%{name: "admin", description: "Admin"}, tenant)
      {:ok, role2} = Roles.create_role(%{name: "user", description: "User"}, tenant)

      # Crear un rol en otro tenant
      other_tenant = insert(:tenant)
      {:ok, _other_role} = Roles.create_role(%{name: "other", description: "Other"}, other_tenant)

      # Listar roles del tenant actual
      roles = Roles.list_roles(tenant)
      assert length(roles) == 2
      assert Enum.map(roles, & &1.id) |> Enum.sort() == [role1.id, role2.id] |> Enum.sort()
    end

    test "get_role! returns role with given id", %{tenant: tenant} do
      {:ok, role} = Roles.create_role(%{name: "admin"}, tenant)
      assert Roles.get_role!(role.id, tenant).id == role.id
    end

    test "update_role with valid data updates the role", %{tenant: tenant} do
      {:ok, role} = Roles.create_role(%{name: "admin"}, tenant)
      update_attrs = %{name: "super_admin", description: "Updated description"}

      {:ok, updated_role} = Roles.update_role(role, update_attrs, tenant)
      assert updated_role.name == "super_admin"
      assert updated_role.description == "Updated description"
    end

    test "delete_role removes the role", %{tenant: tenant} do
      {:ok, role} = Roles.create_role(%{name: "admin"}, tenant)
      {:ok, _} = Roles.delete_role(role, tenant)

      assert_raise Ecto.NoResultsError, fn ->
        Roles.get_role!(role.id, tenant)
      end
    end
  end

  describe "user roles" do
    setup %{tenant: tenant} do
      {:ok, user} = Repo.insert(
        User.changeset(%User{}, %{
          email: "test@example.com",
          hashed_password: "hashedpass123"
        }),
        prefix: tenant.schema_name
      )

      {:ok, role} = Roles.create_role(%{name: "admin"}, tenant)
      
      {:ok, user: user, role: role}
    end

    test "assign_role adds role to user", %{tenant: tenant, user: user, role: role} do
      {:ok, updated_user} = Roles.assign_role(user, role, tenant)
      
      user_roles = updated_user.roles
      assert Enum.any?(user_roles, fn r -> r.id == role.id end)
    end

    test "remove_role removes role from user", %{tenant: tenant, user: user, role: role} do
      {:ok, user_with_role} = Roles.assign_role(user, role, tenant)
      {:ok, updated_user} = Roles.remove_role(user_with_role, role, tenant)
      
      user_roles = updated_user.roles
      refute Enum.any?(user_roles, fn r -> r.id == role.id end)
    end

    test "has_role? checks if user has role", %{tenant: tenant, user: user, role: role} do
      refute Roles.has_role?(user, role, tenant)
      
      {:ok, user_with_role} = Roles.assign_role(user, role, tenant)
      assert Roles.has_role?(user_with_role, role, tenant)
    end

    test "get_user_roles returns all roles for a user", %{tenant: tenant, user: user} do
      {:ok, role1} = Roles.create_role(%{name: "manager"}, tenant)
      {:ok, role2} = Roles.create_role(%{name: "editor"}, tenant)
      
      {:ok, user_with_role1} = Roles.assign_role(user, role1, tenant)
      {:ok, user_with_both_roles} = Roles.assign_role(user_with_role1, role2, tenant)
      
      roles = Roles.get_user_roles(user_with_both_roles, tenant)
      assert length(roles) == 2
      assert Enum.map(roles, & &1.id) |> Enum.sort() == [role1.id, role2.id] |> Enum.sort()
    end
  end
end 