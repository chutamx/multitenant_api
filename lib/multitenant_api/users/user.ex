defmodule MultitenantApi.Users.User do
  use Ecto.Schema
  import Ecto.Changeset
  import Ecto.Query

  @derive {Jason.Encoder, only: [:id, :email, :deleted_at, :inserted_at, :updated_at]}

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true
    field :hashed_password, :string
    field :deleted_at, :naive_datetime

    many_to_many :roles, MultitenantApi.Roles.Role,
      join_through: MultitenantApi.Users.UserRole,
      on_replace: :delete

    timestamps()
  end

  def changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :password, :hashed_password, :deleted_at])
    |> validate_required([:email])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/)
    |> unique_constraint(:email, name: :users_email_index)
    |> validate_password_or_hash()
    |> maybe_hash_password()
  end

  defp validate_password_or_hash(changeset) do
    if changeset.data.id do
      # Si es una actualización, no requerimos password/hashed_password
      changeset
    else
      # Si es una creación, requerimos password o hashed_password
      password = get_change(changeset, :password)
      hashed_password = get_change(changeset, :hashed_password)
      
      cond do
        password != nil -> changeset
        hashed_password != nil -> changeset
        true -> add_error(changeset, :hashed_password, "can't be blank")
      end
    end
  end

  defp maybe_hash_password(%{changes: %{password: password}} = changeset) when is_binary(password) do
    put_change(changeset, :hashed_password, Bcrypt.hash_pwd_salt(password))
  end

  defp maybe_hash_password(changeset), do: changeset

  # Funciones de consulta que soportan prefijos dinámicos
  def get_by_email(email, prefix) do
    from(u in __MODULE__,
      where: u.email == ^email and is_nil(u.deleted_at)
    )
    |> put_prefix(prefix)
    |> MultitenantApi.Repo.one()
  end

  def get_by_id(id, prefix) do
    from(u in __MODULE__,
      where: u.id == ^id and is_nil(u.deleted_at)
    )
    |> put_prefix(prefix)
    |> MultitenantApi.Repo.one()
  end

  # Función auxiliar para establecer el prefijo
  defp put_prefix(query, prefix) do
    %{query | prefix: prefix}
  end
end 