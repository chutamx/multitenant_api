defmodule MultitenantApi.Guardian do
  use Guardian, otp_app: :multitenant_api

  alias MultitenantApi.Users

  @doc """
  Subject for JWT token generation.
  """
  def subject_for_token(user, _claims) do
    {:ok, to_string(user.id)}
  end

  @doc """
  Resource from claims for JWT token verification.
  """
  def resource_from_claims(%{"sub" => id, "tenant" => schema_name, "exp" => exp} = _claims) do
    current_time = System.system_time(:second)
    if exp < current_time do
      {:error, :token_expired}
    else
      case Users.get_user_by_id(schema_name, String.to_integer(id)) do
        {:ok, user} -> {:ok, user}
        _ -> {:error, :resource_not_found}
      end
    end
  end

  def resource_from_claims(_claims) do
    {:error, :invalid_claims}
  end

  def authenticate(email, password, tenant_prefix) do
    case Users.get_user_by_email(tenant_prefix, email) do
      {:ok, nil} -> 
        {:error, :invalid_credentials}
      {:ok, user} -> 
        if Bcrypt.verify_pass(password, user.hashed_password) do
          create_token(user, tenant_prefix)
        else
          {:error, :invalid_credentials}
        end
      _ ->
        {:error, :invalid_credentials}
    end
  end

  defp create_token(user, tenant_prefix) do
    claims = %{tenant: tenant_prefix}
    {:ok, token, _claims} = encode_and_sign(user, claims)
    {:ok, user, token}
  end
end 