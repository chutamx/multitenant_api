defmodule MultitenantApi.Repo.Migrations.CreateRolesPermissions do
  use MultitenantApi.Migration

  def change do
    create table(:roles_permissions, primary_key: false, prefix: get_prefix()) do
      add :role_id, references(:roles, on_delete: :delete_all), null: false
      add :permission_id, references(:permissions, on_delete: :delete_all), null: false
      timestamps()
    end

    create index(:roles_permissions, [:role_id], prefix: get_prefix())
    create index(:roles_permissions, [:permission_id], prefix: get_prefix())
    create index(:roles_permissions, [:role_id, :permission_id], unique: true, prefix: get_prefix())
  end
end
