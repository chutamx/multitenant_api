defmodule MultitenantApi.Factory do
  use ExMachina.Ecto, repo: MultitenantApi.Repo
  alias MultitenantApi.Tenants.SchemaManager

  def tenant_factory do
    tenant = %MultitenantApi.Tenants.Tenant{
      name: sequence(:name, &"Tenant #{&1}"),
      schema_name: sequence(:schema_name, &"tenant_#{&1}")
    }

    # Crear el esquema y las tablas necesarias
    {:ok, _} = SchemaManager.create_schema(tenant.schema_name)
    tenant
  end

  def user_factory do
    %MultitenantApi.Users.User{
      email: sequence(:email, &"user#{&1}@example.com"),
      password: "password123",
      hashed_password: Bcrypt.hash_pwd_salt("password123"),
      deleted_at: nil
    }
  end

  # Las siguientes factories serán implementadas más adelante
  # def user_factory do
  #   %MultitenantApi.Users.User{
  #     email: sequence(:email, &"user#{&1}@example.com"),
  #     password: "password123",
  #     tenant: build(:tenant)
  #   }
  # end

  # def role_factory do
  #   %MultitenantApi.Roles.Role{
  #     name: sequence(:role_name, &"Role #{&1}"),
  #     tenant: build(:tenant)
  #   }
  # end

  # def permission_factory do
  #   %MultitenantApi.Permissions.Permission{
  #     name: sequence(:permission_name, &"Permission #{&1}"),
  #     tenant: build(:tenant)
  #   }
  # end
end