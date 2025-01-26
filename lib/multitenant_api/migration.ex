defmodule MultitenantApi.Migration do
  defmacro __using__(_) do
    quote do
      use Ecto.Migration

      def get_prefix do
        Application.get_env(:multitenant_api, :tenant_migration_prefix, "public")
      end

      def execute_ddl(command, opts \\ []) do
        opts = Keyword.put(opts, :prefix, get_prefix())
        repo().execute_ddl(command, opts)
      end

      def create_table(name, opts \\ [], fun) do
        opts = Keyword.put(opts, :prefix, get_prefix())
        table = table(name, opts)
        create(table)
        fun.(table)
      end

      def create_index(table_name, columns, opts \\ []) do
        opts = Keyword.put(opts, :prefix, get_prefix())
        create(index(table_name, columns, opts))
      end

      def up do
        execute "CREATE SCHEMA IF NOT EXISTS #{get_prefix()}"
        change()
      end

      def down do
        change()
      end
    end
  end
end 