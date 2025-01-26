defmodule MultitenantApi.Roles.RolePermission do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  schema "roles_permissions" do
    belongs_to :role, MultitenantApi.Roles.Role
    belongs_to :permission, MultitenantApi.Permissions.Permission

    timestamps()
  end

  def changeset(role_permission, attrs) do
    role_permission
    |> cast(attrs, [:role_id, :permission_id])
    |> validate_required([:role_id, :permission_id])
    |> unique_constraint([:role_id, :permission_id])
  end
end 