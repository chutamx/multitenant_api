defmodule MultitenantApi.Permissions.Permission do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :name, :description, :inserted_at, :updated_at]}

  schema "permissions" do
    field :name, :string
    field :description, :string

    many_to_many :roles, MultitenantApi.Roles.Role,
      join_through: MultitenantApi.Roles.RolePermission,
      on_replace: :delete

    timestamps()
  end

  def changeset(permission, attrs) do
    permission
    |> cast(attrs, [:name, :description])
    |> validate_required([:name])
    |> unique_constraint(:name)
  end
end 