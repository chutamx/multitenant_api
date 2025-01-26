defmodule MultitenantApi.AuthTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.{Auth, Users.User}

  describe "authentication" do
    setup do
      tenant = insert(:tenant)
      password = "password123"
      {:ok, user} = Repo.insert(
        %User{
          email: "test@example.com",
          password: password,
          hashed_password: Bcrypt.hash_pwd_salt(password)
        },
        prefix: tenant.schema_name
      )
      {:ok, tenant: tenant, user: user, password: password}
    end

    test "authenticate_user returns user with valid credentials", %{tenant: tenant, user: user, password: password} do
      assert {:ok, authenticated_user} = Auth.authenticate_user(tenant.schema_name, user.email, password)
      assert authenticated_user.id == user.id
    end

    test "authenticate_user returns error with invalid password", %{tenant: tenant, user: user} do
      assert {:error, :invalid_credentials} = Auth.authenticate_user(tenant.schema_name, user.email, "wrong_password")
    end

    test "authenticate_user returns error with invalid email", %{tenant: tenant} do
      assert {:error, :invalid_credentials} = Auth.authenticate_user(tenant.schema_name, "wrong@email.com", "password")
    end

    test "authenticate_user returns error with deleted user", %{tenant: tenant, user: user, password: password} do
      {:ok, user} = Repo.update(User.changeset(user, %{deleted_at: NaiveDateTime.utc_now()}), prefix: tenant.schema_name)
      assert {:error, :invalid_credentials} = Auth.authenticate_user(tenant.schema_name, user.email, password)
    end
  end

  describe "token management" do
    setup do
      tenant = insert(:tenant)
      {:ok, user} = Repo.insert(
        %User{
          email: "test@example.com",
          password: "password123",
          hashed_password: Bcrypt.hash_pwd_salt("password123")
        },
        prefix: tenant.schema_name
      )
      {:ok, tenant: tenant, user: user}
    end

    test "generate_token creates valid JWT token", %{user: user, tenant: tenant} do
      assert {:ok, token, _claims} = Auth.generate_token(user, tenant)
      assert is_binary(token)
    end

    test "verify_token returns user with valid token", %{user: user, tenant: tenant} do
      {:ok, token, _claims} = Auth.generate_token(user, tenant)
      assert {:ok, verified_user} = Auth.verify_token(token)
      assert verified_user.id == user.id
    end

    test "verify_token returns error with invalid token" do
      assert {:error, :invalid_token} = Auth.verify_token("invalid_token")
    end

    test "verify_token returns error with expired token", %{user: user, tenant: tenant} do
      current_time = System.system_time(:second)
      {:ok, token, _claims} = Auth.generate_token(user, tenant, %{exp: current_time - 60})
      assert {:error, :token_expired} = Auth.verify_token(token)
    end

    test "token includes tenant information", %{user: user, tenant: tenant} do
      {:ok, _token, claims} = Auth.generate_token(user, tenant)
      assert claims["tenant"] == tenant.schema_name
    end
  end

  describe "password management" do
    setup do
      tenant = insert(:tenant)
      password = "password123"
      {:ok, user} = Repo.insert(
        %User{
          email: "test@example.com",
          password: password,
          hashed_password: Bcrypt.hash_pwd_salt(password)
        },
        prefix: tenant.schema_name
      )
      {:ok, tenant: tenant, user: user, password: password}
    end

    test "verify_password returns true with correct password", %{user: user, password: password} do
      assert Auth.verify_password(password, user.hashed_password)
    end

    test "verify_password returns false with incorrect password", %{user: user} do
      refute Auth.verify_password("wrong_password", user.hashed_password)
    end

    test "hash_password returns different hash for same password" do
      password = "password123"
      hash1 = Auth.hash_password(password)
      hash2 = Auth.hash_password(password)
      refute hash1 == hash2
    end
  end

  describe "session management" do
    setup do
      tenant = insert(:tenant)
      password = "password123"
      {:ok, user} = Repo.insert(
        %User{
          email: "test@example.com",
          password: password,
          hashed_password: Bcrypt.hash_pwd_salt(password)
        },
        prefix: tenant.schema_name
      )
      {:ok, tenant: tenant, user: user, password: password}
    end

    test "create_session creates session with valid credentials", %{tenant: tenant, user: user, password: password} do
      assert {:ok, session} = Auth.create_session(tenant.schema_name, user.email, password)
      assert is_binary(session.token)
      assert is_map(session.claims)
    end

    test "create_session returns error with invalid credentials", %{tenant: tenant} do
      assert {:error, :invalid_credentials} = Auth.create_session(tenant.schema_name, "wrong@email.com", "wrong_password")
    end

    test "get_current_user returns user from valid token", %{user: user, tenant: tenant} do
      {:ok, session} = Auth.create_session(tenant.schema_name, user.email, "password123")
      assert {:ok, current_user} = Auth.get_current_user(session.token)
      assert current_user.id == user.id
    end

    test "get_current_user returns error with invalid token" do
      assert {:error, :invalid_token} = Auth.get_current_user("invalid_token")
    end
  end
end 