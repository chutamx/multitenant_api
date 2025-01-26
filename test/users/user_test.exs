defmodule MultitenantApi.UserTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.Users.User

  describe "user validations" do
    test "valid user attributes" do
      _tenant = insert(:tenant)
      attrs = %{email: "test@example.com", hashed_password: "hashedpass123"}
      changeset = User.changeset(%User{}, attrs)

      assert changeset.valid?
      assert get_change(changeset, :email) == "test@example.com"
      assert get_change(changeset, :hashed_password) == "hashedpass123"
    end

    test "email is required" do
      changeset = User.changeset(%User{}, %{hashed_password: "hashedpass123"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).email
    end

    test "hashed_password is required" do
      changeset = User.changeset(%User{}, %{email: "test@example.com"})
      refute changeset.valid?
      assert "can't be blank" in errors_on(changeset).hashed_password
    end

    test "email format must be valid" do
      attrs = %{email: "invalid-email", hashed_password: "hashedpass123"}
      changeset = User.changeset(%User{}, attrs)
      refute changeset.valid?
      assert "has invalid format" in errors_on(changeset).email
    end

    test "email must be unique within tenant" do
      tenant = insert(:tenant)
      attrs = %{email: "test@example.com", hashed_password: "hashedpass123"}

      # Crear primer usuario
      {:ok, _user} = Repo.insert(User.changeset(%User{}, attrs), prefix: tenant.schema_name)

      # Intentar crear segundo usuario con mismo email
      {:error, changeset} = 
        User.changeset(%User{}, attrs)
        |> Repo.insert(prefix: tenant.schema_name)

      assert "has already been taken" in errors_on(changeset).email
    end

    test "soft delete only updates deleted_at" do
      tenant = insert(:tenant)
      attrs = %{email: "test@example.com", hashed_password: "hashedpass123"}
      
      {:ok, user} = Repo.insert(User.changeset(%User{}, attrs), prefix: tenant.schema_name)
      changeset = User.changeset(user, %{deleted_at: NaiveDateTime.utc_now()})
      
      assert changeset.valid?
      assert get_change(changeset, :deleted_at)
      refute get_change(changeset, :email)
      refute get_change(changeset, :hashed_password)
    end
  end

  describe "user queries" do
    setup do
      tenant = insert(:tenant)
      {:ok, user} = Repo.insert(
        User.changeset(%User{}, %{
          email: "test@example.com",
          hashed_password: "hashedpass123"
        }),
        prefix: tenant.schema_name
      )
      
      {:ok, tenant: tenant, user: user}
    end

    test "get_by_email returns user when active", %{tenant: tenant, user: user} do
      assert User.get_by_email(user.email, tenant.schema_name).id == user.id
    end

    test "get_by_email returns nil when deleted", %{tenant: tenant, user: user} do
      # Marcar usuario como eliminado
      {:ok, _} = user
        |> User.changeset(%{deleted_at: NaiveDateTime.utc_now()})
        |> Repo.update(prefix: tenant.schema_name)

      refute User.get_by_email(user.email, tenant.schema_name)
    end

    test "get_by_id returns user when active", %{tenant: tenant, user: user} do
      assert User.get_by_id(user.id, tenant.schema_name).id == user.id
    end

    test "get_by_id returns nil when deleted", %{tenant: tenant, user: user} do
      # Marcar usuario como eliminado
      {:ok, _} = user
        |> User.changeset(%{deleted_at: NaiveDateTime.utc_now()})
        |> Repo.update(prefix: tenant.schema_name)

      refute User.get_by_id(user.id, tenant.schema_name)
    end
  end
end 