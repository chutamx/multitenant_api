defmodule MultitenantApi.Seeds.TenantSeeds do
  alias MultitenantApi.Repo
  alias MultitenantApi.Permissions.Permission
  alias MultitenantApi.Roles.{Role, RolePermission}
  alias MultitenantApi.Users.{User, UserRole}
  require Logger

  def run(prefix) do
    Logger.info("Iniciando seeds para tenant: #{prefix}")

    # Crear permisos básicos
    {:ok, read_users} = create_permission("read:users", "Puede leer usuarios", prefix)
    {:ok, write_users} = create_permission("write:users", "Puede crear/editar usuarios", prefix)
    {:ok, delete_users} = create_permission("delete:users", "Puede eliminar usuarios", prefix)
    {:ok, read_roles} = create_permission("read:roles", "Puede leer roles", prefix)
    {:ok, write_roles} = create_permission("write:roles", "Puede crear/editar roles", prefix)

    # Crear roles básicos
    {:ok, admin_role} = create_role("admin", "Administrador del sistema", [
      read_users, write_users, delete_users,
      read_roles, write_roles
    ], prefix)

    {:ok, user_role} = create_role("user", "Usuario regular", [
      read_users
    ], prefix)

    # Crear usuarios de prueba
    {:ok, _admin_user} = create_user("admin@example.com", "adminpassword", [admin_role], prefix)
    {:ok, _test_user} = create_user("user@example.com", "userpassword", [user_role], prefix)

    Logger.info("Seeds completados exitosamente para tenant: #{prefix}")
    :ok
  end

  defp create_permission(name, description, prefix) do
    %Permission{}
    |> Permission.changeset(%{name: name, description: description})
    |> Repo.insert(prefix: prefix)
  end

  defp create_role(name, description, permissions, prefix) do
    {:ok, role} = %Role{}
    |> Role.changeset(%{name: name, description: description})
    |> Repo.insert(prefix: prefix)

    # Asociar permisos al rol
    Enum.each(permissions, fn permission ->
      %RolePermission{}
      |> RolePermission.changeset(%{
        role_id: role.id,
        permission_id: permission.id
      })
      |> Repo.insert(prefix: prefix)
    end)

    {:ok, role}
  end

  defp create_user(email, password, roles, prefix) do
    {:ok, user} = %User{}
    |> User.changeset(%{
      email: email,
      hashed_password: Bcrypt.hash_pwd_salt(password)
    })
    |> Repo.insert(prefix: prefix)

    # Asociar roles al usuario
    Enum.each(roles, fn role ->
      %UserRole{}
      |> UserRole.changeset(%{
        user_id: user.id,
        role_id: role.id
      })
      |> Repo.insert(prefix: prefix)
    end)

    {:ok, user}
  end
end 