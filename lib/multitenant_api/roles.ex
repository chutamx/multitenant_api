defmodule MultitenantApi.Roles do
  import Ecto.Query
  alias MultitenantApi.Repo
  alias MultitenantApi.Roles.{Role, RolePermission}
  alias MultitenantApi.Users.{User, UserRole}
  alias MultitenantApi.Permissions.Permission

  defp get_schema_name(tenant) when is_binary(tenant), do: tenant
  defp get_schema_name(%{schema_name: schema_name}), do: schema_name

  def list_roles(tenant) do
    Repo.all(Role, prefix: get_schema_name(tenant))
  end

  def get_role!(id, tenant) do
    Repo.get!(Role, id, prefix: get_schema_name(tenant))
  end

  def create_role(attrs, tenant) do
    name = attrs[:name] || attrs["name"]
    schema_name = get_schema_name(tenant)
    # Verificar si ya existe un rol con el mismo nombre en este tenant
    case Repo.get_by(Role, [name: name], prefix: schema_name) do
      nil ->
        %Role{}
        |> Role.changeset(attrs)
        |> Repo.insert(prefix: schema_name)
      _existing_role ->
        {:error, Role.changeset(%Role{}, attrs)
          |> Ecto.Changeset.add_error(:name, "has already been taken")}
    end
  end

  def update_role(%Role{} = role, attrs, tenant) do
    role
    |> Role.changeset(attrs)
    |> Repo.update(prefix: get_schema_name(tenant))
  end

  def delete_role(%Role{} = role, tenant) do
    Repo.delete(role, prefix: get_schema_name(tenant))
  end

  def assign_role({:ok, %User{} = user}, %Role{} = role, tenant) do
    assign_role(user, role, tenant)
  end

  def assign_role(%User{} = user, %Role{} = role, tenant) do
    schema_name = get_schema_name(tenant)
    result = %UserRole{}
    |> UserRole.changeset(%{user_id: user.id, role_id: role.id})
    |> Repo.insert(prefix: schema_name)

    case result do
      {:ok, _user_role} -> 
        {:ok, Repo.get!(User, user.id, prefix: schema_name) |> Repo.preload(:roles, prefix: schema_name)}
      error -> error
    end
  end

  def remove_role(%User{} = user, %Role{} = role, tenant) do
    schema_name = get_schema_name(tenant)
    {count, _} = from(ur in UserRole,
      where: ur.user_id == ^user.id and ur.role_id == ^role.id
    )
    |> Repo.delete_all(prefix: schema_name)
    
    if count > 0 do
      {:ok, Repo.get!(User, user.id, prefix: schema_name) |> Repo.preload(:roles, prefix: schema_name)}
    else
      {:error, :not_found}
    end
  end

  def has_role?(%User{} = user, %Role{} = role, tenant) do
    schema_name = get_schema_name(tenant)
    user = Repo.preload(user, :roles, prefix: schema_name)
    Enum.any?(user.roles, fn r -> r.id == role.id end)
  end

  def get_user_roles(%User{} = user, tenant) do
    schema_name = get_schema_name(tenant)
    user = Repo.get!(User, user.id, prefix: schema_name)
    |> Repo.preload(:roles, prefix: schema_name)
    user.roles
  end

  def assign_permission(role_id, permission_id, tenant) do
    schema_name = get_schema_name(tenant)
    with %Role{} = role <- Repo.get(Role, role_id, prefix: schema_name),
         %Permission{} = permission <- Repo.get(Permission, permission_id, prefix: schema_name),
         {:ok, role_permission} <- %RolePermission{}
                                  |> RolePermission.changeset(%{role_id: role.id, permission_id: permission.id})
                                  |> Repo.insert(prefix: schema_name) do
      {:ok, role_permission}
    else
      nil -> {:error, :not_found}
      error -> error
    end
  end

  def remove_permission(role_id, permission_id, tenant) do
    from(rp in RolePermission,
      where: rp.role_id == ^role_id and rp.permission_id == ^permission_id
    )
    |> Repo.delete_all(prefix: get_schema_name(tenant))
  end

  def list_role_permissions(role_id, tenant) do
    schema_name = get_schema_name(tenant)
    Role
    |> Repo.get!(role_id, prefix: schema_name)
    |> Repo.preload(:permissions, prefix: schema_name)
    |> Map.get(:permissions)
  end
end 