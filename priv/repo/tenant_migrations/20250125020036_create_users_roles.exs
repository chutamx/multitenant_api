defmodule MultitenantApi.Repo.Migrations.CreateUsersRoles do
  use MultitenantApi.Migration

  def change do
    create table(:users_roles, primary_key: false, prefix: get_prefix()) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :role_id, references(:roles, on_delete: :delete_all), null: false
      timestamps()
    end

    create index(:users_roles, [:user_id], prefix: get_prefix())
    create index(:users_roles, [:role_id], prefix: get_prefix())
    create index(:users_roles, [:user_id, :role_id], unique: true, prefix: get_prefix())
  end
end
