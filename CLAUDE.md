# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
mix setup           # Install deps, create DB, run migrations, seed
mix phx.server      # Start server on port 4000
mix test            # Run all tests
mix test path/to/test_file.exs:42  # Run a single test
mix ecto.migrate    # Run public schema migrations
mix ecto.reset      # Drop and recreate everything
```

## Architecture Overview

Multi-tenant SaaS API using **schema-per-tenant** PostgreSQL isolation. Each tenant gets its own PostgreSQL schema (e.g., `tenant_abc`) with identical tables. The public schema holds only the `tenants` table.

**Database layout:**
- `public.tenants` — tenant registry (name, schema_name)
- `<schema_name>.users`, `.roles`, `.permissions`, `.users_roles`, `.roles_permissions` — tenant-isolated data

**Request lifecycle:**
1. `TenantPlug` — reads `X-Tenant-ID` header (schema name) or extracts subdomain, validates schema exists in `pg_namespace`, stores schema name in the process dictionary via `Repo.set_tenant_prefix/1`
2. `AuthPlug` — Guardian pipeline: verifies `Authorization: Bearer <token>`, loads user from correct tenant schema
3. `AuthorizePlug` — checks `has_permission?(user_id, permission_name, schema)` via RBAC join query

**Process-level tenant prefix:** `Process.put(:tenant_prefix, schema)` is picked up by `Repo.default_options/1` and automatically applied to all Ecto queries. This is the mechanism that routes all queries to the correct schema.

## Key Modules

| Module | Purpose |
|--------|---------|
| `MultitenantApi.Repo` | Ecto repo; overrides `default_options/1` to inject tenant prefix |
| `MultitenantApi.Tenants.SchemaManager` | Creates/drops PostgreSQL schemas; runs tenant migrations |
| `MultitenantApi.Auth.Guardian` | JWT encoding/verification; 24-hour tokens, claims include `tenant` (schema name) |
| `MultitenantApi.Auth.Permissions` | RBAC queries: `has_permission?/3`, `list_user_permissions/2` |
| `MultitenantApiWeb.Plugs.TenantPlug` | Tenant resolution and prefix assignment |
| `MultitenantApiWeb.Plugs.AuthorizePlug` | Per-route permission enforcement |

## Migration Conventions

- **Public migrations** (`priv/repo/migrations/`) — only for the `tenants` table
- **Tenant migrations** (`priv/repo/tenant_migrations/`) — run inside each tenant's schema; use the `MultitenantApi.Migration` macro which exposes `get_prefix()` to reference the current schema

When adding a new table that belongs to tenants, create a tenant migration (not a public one). `SchemaManager.create_schema/1` runs all tenant migrations when a new tenant is created.

## Authentication

JWT via Guardian (HS256, 24-hour expiry). Token claims: `sub` (user id), `tenant` (schema name), `iss` ("multitenant_api"). `Guardian.resource_from_claims/1` validates expiry and fetches the user from the correct tenant schema. No refresh token mechanism exists.

Secret key: `GUARDIAN_SECRET_KEY` env var in production; hardcoded in `config/dev.exs` and `config/test.exs`.

## Testing

- `DataCase` — database tests; uses SQL Sandbox in manual mode
- `ConnCase` — controller/plug tests; sets up a tenant schema automatically
- Factories (`test/support/factory.ex`) via ExMachina; `tenant_factory` automatically creates the PostgreSQL schema and runs migrations
- `TestSchema` module provides table creation used in test env instead of running full tenant migrations
