defmodule MultitenantApi.Auth do
  @moduledoc """
  The Auth context.
  """

  alias MultitenantApi.{Users, Users.User, Tenants.Tenant}
  alias Bcrypt

  @doc """
  Authenticates a user by email and password.
  """
  def authenticate_user(schema_name, email, password) do
    case Users.get_user_by_email(schema_name, email) do
      {:ok, nil} -> {:error, :invalid_credentials}
      {:ok, %User{deleted_at: deleted_at}} when not is_nil(deleted_at) -> {:error, :invalid_credentials}
      {:ok, user} -> verify_user_password(user, password)
      _ -> {:error, :invalid_credentials}
    end
  end

  @doc """
  Verifies if the given password matches the user's hashed password.
  """
  def verify_password(password, hashed_password) do
    Bcrypt.verify_pass(password, hashed_password)
  end

  @doc """
  Hashes a password using Bcrypt.
  """
  def hash_password(password) do
    Bcrypt.hash_pwd_salt(password)
  end

  @doc """
  Generates a JWT token for a user.
  """
  def generate_token(user_or_result, tenant, claims \\ %{})

  def generate_token({:ok, user}, tenant, claims) do
    generate_token(user, tenant, claims)
  end

  def generate_token(%User{} = user, %Tenant{} = tenant, claims) do
    do_generate_token(user, tenant, claims)
  end

  def generate_token(%User{} = user, %{schema_name: _} = tenant, claims) do
    do_generate_token(user, tenant, claims)
  end

  defp do_generate_token(user, tenant, claims) do
    token_claims = Map.merge(%{
      sub: user.id,
      email: user.email,
      tenant: tenant.schema_name,
      exp: System.system_time(:second) + 24 * 60 * 60 # 24 hours
    }, claims)

    case MultitenantApi.Guardian.encode_and_sign(user, token_claims) do
      {:ok, token, claims} -> {:ok, token, claims}
      error -> error
    end
  end

  @doc """
  Verifies a JWT token and returns the user.
  """
  def verify_token(token) do
    case MultitenantApi.Guardian.decode_and_verify(token) do
      {:ok, claims} ->
        case Users.get_user_by_id(claims["tenant"], String.to_integer(claims["sub"])) do
          {:ok, nil} -> {:error, :invalid_token}
          {:ok, user} -> {:ok, user}
          _ -> {:error, :invalid_token}
        end
      {:error, :token_expired} -> {:error, :token_expired}
      {:error, _reason} -> {:error, :invalid_token}
    end
  end

  @doc """
  Creates a session for a user.
  """
  def create_session(schema_name, email, password) do
    case authenticate_user(schema_name, email, password) do
      {:ok, user} ->
        tenant = %Tenant{schema_name: schema_name}
        case generate_token(user, tenant) do
          {:ok, token, claims} -> {:ok, %{token: token, claims: claims}}
          error -> error
        end
      error -> error
    end
  end

  @doc """
  Gets the current user from a token.
  """
  def get_current_user(token) do
    case verify_token(token) do
      {:ok, user} -> {:ok, user}
      error -> error
    end
  end

  defp verify_user_password(user, password) do
    if verify_password(password, user.hashed_password) do
      {:ok, user}
    else
      {:error, :invalid_credentials}
    end
  end
end 