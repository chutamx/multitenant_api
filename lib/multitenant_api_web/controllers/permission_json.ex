defmodule MultitenantApiWeb.PermissionJSON do
  def index(%{permissions: permissions}) do
    %{data: for(permission <- permissions, do: data(permission))}
  end

  def show(%{permission: permission}) do
    %{data: data(permission)}
  end

  def error(%{changeset: changeset}) do
    %{errors: Ecto.Changeset.traverse_errors(changeset, &translate_error/1)}
  end

  defp data(permission) do
    %{
      id: permission.id,
      name: permission.name,
      description: permission.description,
      inserted_at: permission.inserted_at,
      updated_at: permission.updated_at
    }
  end

  defp translate_error({msg, opts}) do
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end
end 