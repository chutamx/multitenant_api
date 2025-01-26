# Prueba Técnica - Requerimientos Simplificados

## 1. Requerimientos Generales

- **Lenguaje**: Elixir (idealmente Phoenix + Ecto)
- **Base de datos**: PostgreSQL o MySQL
- **Multitenancy**: Cada tenant con usuarios, roles y permisos independientes
  - Usar tenant_id o esquemas separados
- **Roles y Permisos**:
  - Roles mínimos: "Administrador" y "Usuario"
  - Varios permisos pueden asignarse a un rol, y varios roles a un usuario
- **Autenticación**: Con JWT o sesiones, validando tenant del usuario
- **Autorización**: Control de acceso a endpoints o acciones según roles y permisos
- **Endpoints**: API JSON y Documentación (README con instalación, config y explicación del modelo)

## 2. Alcance Funcional Mínimo

### Gestión de Tenants
- Crear (POST /api/tenants) y listar (GET /api/tenants)
- Opcional: Actualizar o eliminar

### Gestión de Usuarios
- Crear usuario asignado a un tenant y al menos un rol
- Listar y editar usuarios de un tenant
- Eliminar (soft-delete o borrado físico)
- Autenticación por tenant (credenciales + tenant_id)

### Roles y Permisos
- Crear, editar, eliminar roles en un tenant
- Gestionar permisos asociados a cada rol
- Asignar roles a usuarios y definir sus permisos

### Autorización
- Un usuario con rol "Administrador" puede modificar roles/usuarios de su tenant
- Un usuario con rol "Usuario" no puede realizar operaciones de administración

## 3. Lógica de Negocio

### Modelo de Datos
- Tablas mínimas: tenants, users, roles, permissions, y tablas intermedias para relaciones muchos a muchos

### Multitenancy
- Filtrar datos por tenant_id o usar esquemas separados

### Autenticación y Autorización
- Definir la creación/validación de tokens o sesiones
- Implementar plugs/policies para verificación de permisos

## 4. Criterios de Evaluación

- **Calidad de Código**: Organización, legibilidad, buenas prácticas, configuración
- **Diseño de BD**: Relación de tablas coherente y uso correcto de migraciones
- **Manejo de Multitenancy**: Aislamiento de datos por tenant
- **Roles y Permisos**: Asociación y validación claras
- **Pruebas**: ExUnit, Phoenix.ConnTest, etc.
- **Documentación**: Un README con pasos para levantar el proyecto y explicación básica de la arquitectura 