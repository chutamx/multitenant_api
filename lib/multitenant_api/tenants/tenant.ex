defmodule MultitenantApi.Tenants.Tenant do
  use Ecto.Schema
  import Ecto.Changeset

  @derive {Jason.Encoder, only: [:id, :name, :schema_name, :inserted_at, :updated_at]}
  schema "tenants" do
    field :name, :string
    field :schema_name, :string

    timestamps()
  end

  @doc """
  Changeset para validar y crear/actualizar un tenant.
  
  Validaciones:
  - name: requerido, mínimo 3 caracteres
  - schema_name: requerido, solo letras minúsculas, números y guiones bajos
  - Ambos campos deben ser únicos
  """
  def changeset(tenant, attrs) do
    tenant
    |> cast(attrs, [:name, :schema_name])
    |> validate_required([:name, :schema_name])
    |> validate_length(:name, min: 3)
    |> validate_format(:schema_name, ~r/^[a-z0-9_]+$/, 
       message: "must contain only lowercase letters, numbers, and underscores")
    |> unique_constraint(:name)
    |> unique_constraint(:schema_name)
  end
end 