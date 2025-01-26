defmodule MultitenantApi.Users.UserRole do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  schema "users_roles" do
    belongs_to :user, MultitenantApi.Users.User
    belongs_to :role, MultitenantApi.Roles.Role

    timestamps()
  end

  def changeset(user_role, attrs) do
    user_role
    |> cast(attrs, [:user_id, :role_id])
    |> validate_required([:user_id, :role_id])
    |> unique_constraint([:user_id, :role_id])
  end
end 