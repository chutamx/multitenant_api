defmodule MultitenantApi.Repo.Migrations.CreateTenants do
  use Ecto.Migration

  def change do
    create table(:tenants) do
      add :name, :string, null: false
      add :schema_name, :string, null: false

      timestamps()
    end

    create unique_index(:tenants, [:name])
    create unique_index(:tenants, [:schema_name])
  end
end
