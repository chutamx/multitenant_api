defmodule MultitenantApi.Tenants.SchemaManagerTest do
  use MultitenantApi.DataCase
  import MultitenantApi.Factory
  alias MultitenantApi.Tenants.SchemaManager

  describe "schema management" do
    test "creates schema when tenant is created" do
      tenant = insert(:tenant)
      
      # Verificar que el esquema existe
      assert SchemaManager.schema_exists?(tenant.schema_name)
    end

    test "schema creation includes required tables" do
      tenant = insert(:tenant)
      
      # Verificar que las tablas necesarias existen en el esquema
      required_tables = ["users", "roles", "permissions", "users_roles", "roles_permissions"]
      
      for table <- required_tables do
        assert SchemaManager.table_exists?(tenant.schema_name, table),
               "Table #{table} should exist in schema #{tenant.schema_name}"
      end
    end

    test "schema is isolated from other tenants" do
      tenant1 = insert(:tenant)
      tenant2 = insert(:tenant)

      # Insertar datos en el esquema del tenant1
      {:ok, _} = SchemaManager.execute_in_schema(tenant1.schema_name, fn ->
        Repo.query!("CREATE TABLE test_table (id serial primary key, name text)")
        Repo.query!("INSERT INTO test_table (name) VALUES ($1)", ["test data"])
      end)

      # Verificar que la tabla no existe en el esquema del tenant2
      refute SchemaManager.table_exists?(tenant2.schema_name, "test_table")
    end

    test "handles schema creation errors gracefully" do
      # Intentar crear un esquema con nombre inválido
      assert {:error, _} = SchemaManager.create_schema("invalid-schema-name")
    end

    test "cleanup removes schema and all its data" do
      tenant = insert(:tenant)
      
      # Verificar que el esquema existe
      assert SchemaManager.schema_exists?(tenant.schema_name)
      
      # Limpiar el esquema
      assert :ok = SchemaManager.drop_schema(tenant.schema_name)
      
      # Verificar que el esquema ya no existe
      refute SchemaManager.schema_exists?(tenant.schema_name)
    end
  end
end 