defmodule MultitenantApi.Roles.Role do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :name, :description, :inserted_at, :updated_at]}

  schema "roles" do
    field :name, :string
    field :description, :string

    many_to_many :permissions, MultitenantApi.Permissions.Permission,
      join_through: MultitenantApi.Roles.RolePermission,
      on_replace: :delete

    many_to_many :users, MultitenantApi.Users.User,
      join_through: MultitenantApi.Users.UserRole,
      on_replace: :delete

    timestamps()
  end

  def changeset(role, attrs) do
    role
    |> cast(attrs, [:name, :description])
    |> validate_required([:name])
  end
end 