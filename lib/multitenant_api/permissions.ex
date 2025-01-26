defmodule MultitenantApi.Permissions do
  import Ecto.Query
  alias MultitenantApi.Repo
  alias MultitenantApi.Permissions.Permission
  alias MultitenantApi.Roles.{Role, RolePermission}
  alias MultitenantApi.Users.User

  defp get_schema_name(tenant) when is_binary(tenant), do: tenant
  defp get_schema_name(%{schema_name: schema_name}), do: schema_name

  def list_permissions(prefix) do
    Repo.all(Permission, prefix: get_schema_name(prefix))
  end

  def get_permission!(id, prefix) do
    Repo.get!(Permission, id, prefix: get_schema_name(prefix))
  end

  def create_permission(attrs, prefix) do
    name = attrs[:name] || attrs["name"]
    schema_name = get_schema_name(prefix)
    # Verificar si ya existe un permiso con el mismo nombre en este tenant
    case Repo.get_by(Permission, [name: name], prefix: schema_name) do
      nil ->
        %Permission{}
        |> Permission.changeset(attrs)
        |> Repo.insert(prefix: schema_name)
      _existing_permission ->
        {:error, Permission.changeset(%Permission{}, attrs)
          |> Ecto.Changeset.add_error(:name, "has already been taken")}
    end
  end

  def update_permission(%Permission{} = permission, attrs, prefix) do
    permission
    |> Permission.changeset(attrs)
    |> Repo.update(prefix: get_schema_name(prefix))
  end

  def delete_permission(%Permission{} = permission, prefix) do
    Repo.delete(permission, prefix: get_schema_name(prefix))
  end

  def get_by_name(name, prefix) do
    Repo.get_by(Permission, name: name, prefix: get_schema_name(prefix))
  end

  def grant_permission(%Role{} = role, %Permission{} = permission, prefix) do
    schema_name = get_schema_name(prefix)
    %RolePermission{}
    |> RolePermission.changeset(%{role_id: role.id, permission_id: permission.id})
    |> Repo.insert(prefix: schema_name)
    |> case do
      {:ok, _} -> {:ok, Repo.preload(role, :permissions, prefix: schema_name, force: true)}
      error -> error
    end
  end

  def revoke_permission(%Role{} = role, %Permission{} = permission, prefix) do
    schema_name = get_schema_name(prefix)
    {count, _} = from(rp in RolePermission,
      where: rp.role_id == ^role.id and rp.permission_id == ^permission.id
    )
    |> Repo.delete_all(prefix: schema_name)
    
    if count > 0 do
      {:ok, Repo.preload(role, :permissions, prefix: schema_name, force: true)}
    else
      {:error, :not_found}
    end
  end

  def has_permission?(%Role{} = role, %Permission{} = permission, prefix) do
    schema_name = get_schema_name(prefix)
    role = Repo.preload(role, :permissions, prefix: schema_name)
    Enum.any?(role.permissions, fn p -> p.id == permission.id end)
  end

  def get_role_permissions(%Role{} = role, prefix) do
    schema_name = get_schema_name(prefix)
    role = Repo.preload(role, :permissions, prefix: schema_name)
    role.permissions
  end

  def user_has_permission?(%User{} = user, %Permission{} = permission, prefix) do
    schema_name = get_schema_name(prefix)
    user = Repo.preload(user, :roles, prefix: schema_name)
    Enum.any?(user.roles, fn role ->
      has_permission?(role, permission, schema_name)
    end)
  end
end 