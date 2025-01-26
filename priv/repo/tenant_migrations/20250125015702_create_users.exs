defmodule MultitenantApi.Repo.Migrations.CreateUsers do
  use MultitenantApi.Migration

  def change do
    create table(:users, prefix: get_prefix()) do
      add :email, :string, null: false
      add :hashed_password, :string, null: false
      add :deleted_at, :utc_datetime
      timestamps()
    end

    create index(:users, [:email], unique: true, prefix: get_prefix())
  end
end
