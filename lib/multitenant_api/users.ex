defmodule MultitenantApi.Users do
  @moduledoc """
  The Users context.
  """

  import Ecto.Query, warn: false
  alias MultitenantApi.Repo
  alias MultitenantApi.Users.{User, UserRole}
  alias MultitenantApi.Tenants.SchemaManager

  @doc """
  Gets a user by email in a specific schema.
  """
  def get_user_by_email(schema_name, email) when is_binary(schema_name) and is_binary(email) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      Repo.get_by(User, email: email)
    end)
  end

  @doc """
  Gets a user by ID in a specific schema.
  """
  def get_user_by_id(schema_name, id) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      Repo.get(User, id)
    end)
  end

  @doc """
  Creates a user.
  """
  def create_user(schema_name, attrs \\ %{}) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      %User{}
      |> User.changeset(attrs)
      |> Repo.insert()
    end)
  end

  @doc """
  Updates a user.
  """
  def update_user(schema_name, %User{} = user, attrs) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      user
      |> User.changeset(attrs)
      |> Repo.update()
    end)
  end

  @doc """
  Deletes a user (soft delete).
  """
  def delete_user(schema_name, %User{} = user) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      now = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)
      user
      |> User.changeset(%{deleted_at: now})
      |> Repo.update()
    end)
  end

  @doc """
  Returns the list of users in a specific schema.
  """
  def list_users(schema_name) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      User
      |> where([u], is_nil(u.deleted_at))
      |> Repo.all()
    end)
  end

  @doc """
  Gets a single user.
  Raises `Ecto.NoResultsError` if the User does not exist.
  """
  def get_user!(schema_name, id) when is_binary(schema_name) do
    SchemaManager.execute_in_schema(schema_name, fn ->
      User
      |> where([u], is_nil(u.deleted_at))
      |> Repo.get!(id)
    end)
  end

  def assign_role(user_id, role_id, prefix) do
    %UserRole{}
    |> UserRole.changeset(%{user_id: user_id, role_id: role_id})
    |> Repo.insert(prefix: prefix)
  end

  def remove_role(user_id, role_id, prefix) do
    from(ur in UserRole,
      where: ur.user_id == ^user_id and ur.role_id == ^role_id
    )
    |> Repo.delete_all(prefix: prefix)
  end

  def get_by_email(email, prefix) do
    User
    |> where([u], is_nil(u.deleted_at))
    |> Repo.get_by([email: email], prefix: prefix)
  end
end 