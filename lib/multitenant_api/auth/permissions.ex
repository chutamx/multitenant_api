defmodule MultitenantApi.Auth.Permissions do
  import Ecto.Query
  alias MultitenantApi.Repo
  alias MultitenantApi.Users.UserRole
  alias MultitenantApi.Roles.{Role, RolePermission}
  alias MultitenantApi.Permissions.Permission

  def has_permission?(user_id, permission_name, tenant_prefix) when is_binary(tenant_prefix) do
    query =
      from p in Permission,
        join: rp in RolePermission,
        on: rp.permission_id == p.id,
        join: r in Role,
        on: r.id == rp.role_id,
        join: ur in UserRole,
        on: ur.role_id == r.id,
        where: ur.user_id == ^user_id and p.name == ^permission_name,
        select: count(p.id)

    try do
      case Repo.one(query, prefix: tenant_prefix) do
        nil -> {:ok, false}
        0 -> {:ok, false}
        _ -> {:ok, true}
      end
    rescue
      Postgrex.Error -> {:error, :schema_error}
      _ -> {:error, :unknown_error}
    end
  end

  def has_permission?(_, _, _), do: {:error, :invalid_params}

  def list_user_permissions(user_id, tenant_prefix) when is_binary(tenant_prefix) do
    query =
      from p in Permission,
        join: rp in RolePermission,
        on: rp.permission_id == p.id,
        join: r in Role,
        on: r.id == rp.role_id,
        join: ur in UserRole,
        on: ur.role_id == r.id,
        where: ur.user_id == ^user_id,
        distinct: true,
        select: p.name

    try do
      {:ok, Repo.all(query, prefix: tenant_prefix)}
    rescue
      Postgrex.Error -> {:error, :schema_error}
      _ -> {:error, :unknown_error}
    end
  end

  def list_user_permissions(_, _), do: {:error, :invalid_params}

  def list_user_roles(user_id, tenant_prefix) when is_binary(tenant_prefix) do
    query =
      from r in Role,
        join: ur in UserRole,
        on: ur.role_id == r.id,
        where: ur.user_id == ^user_id,
        select: r.name

    try do
      {:ok, Repo.all(query, prefix: tenant_prefix)}
    rescue
      Postgrex.Error -> {:error, :schema_error}
      _ -> {:error, :unknown_error}
    end
  end

  def list_user_roles(_, _), do: {:error, :invalid_params}
end 