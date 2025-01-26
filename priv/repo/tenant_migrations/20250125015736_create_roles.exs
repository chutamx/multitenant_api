defmodule MultitenantApi.Repo.Migrations.CreateRoles do
  use MultitenantApi.Migration

  def change do
    create table(:roles, prefix: get_prefix()) do
      add :name, :string, null: false
      add :description, :string
      timestamps()
    end

    create unique_index(:roles, [:name], prefix: get_prefix(), name: :roles_name_index)
  end
end
