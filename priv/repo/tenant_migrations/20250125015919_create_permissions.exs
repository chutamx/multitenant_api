defmodule MultitenantApi.Repo.Migrations.CreatePermissions do
  use MultitenantApi.Migration

  def change do
    create table(:permissions, prefix: get_prefix()) do
      add :name, :string, null: false
      add :description, :string
      timestamps()
    end

    create index(:permissions, [:name], unique: true, prefix: get_prefix())
  end
end
