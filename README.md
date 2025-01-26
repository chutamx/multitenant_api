# Multitenant API

API desarrollada en Elixir/Phoenix que proporciona gestión de tenants, usuarios, roles y permisos.

## 🚀 Características Principales

- Sistema multiinquilino con aislamiento completo de datos
- Autenticación JWT por tenant
- Gestión de roles y permisos granular
- API RESTful completa
- Pruebas automatizadas

## 📋 Requisitos Previos

- Elixir 1.14 o superior
- Erlang/OTP 25 o superior
- PostgreSQL 12 o superior
- Mix (gestor de dependencias de Elixir)

## 🛠 Instalación

1. Clonar el repositorio:
```bash
git clone <repository-url>
cd multitenant_api
```

2. Configurar la base de datos:
   La configuración por defecto en `config/dev.exs` usa:
   ```elixir
   username: "postgres"
   password: "postgres"
   hostname: "localhost"
   database: "multitenant_api_dev"
   ```
   Si necesitas modificar estos valores, edita directamente el archivo `config/dev.exs`

3. Configurar el proyecto (instala dependencias, crea la base de datos, ejecuta migraciones y seeds):
```bash
mix setup
```

4. Iniciar el servidor Phoenix:
```bash
mix phx.server
```

La API estará disponible en `http://localhost:4000/api`

## 🏗 Arquitectura

### Estructura de Base de Datos

```
┌─────────────┐     ┌──────────┐     ┌────────────┐
│   Tenants   │ 1:n │  Users   │ n:m │   Roles    │
└─────────────┘     └──────────┘     └────────────┘
                         n:1              n:m
                    ┌──────────────┐  ┌────────────┐
                    │ User Sessions│  │ Permissions │
                    └──────────────┘  └────────────┘
```

### Multitenancy

El sistema utiliza esquemas separados de PostgreSQL para cada tenant, garantizando un aislamiento completo de datos.

## 📡 API Endpoints

### Autenticación

```http
POST /api/auth/login
Content-Type: application/json
X-Tenant-ID: tenant_1

# Request
{
    "email": "user@example.com",
    "password": "password123"
}

# Response 200 OK
{
    "data": {
        "token": "eyJhbGciOiJIUzI1NiIs...",
        "user": {
            "id": 1,
            "email": "user@example.com",
            "roles": ["admin"]
        }
    }
}

# Response 401 Unauthorized
{
    "error": "Credenciales inválidas"
}

# Response 401 Unauthorized (Tenant no encontrado)
{
    "error": "Tenant no encontrado"
}
```

### JSON Web Tokens (JWT)

Los tokens JWT contienen la siguiente información:

```json
{
  "sub": "1",              // ID del usuario
  "tenant": "tenant_1",    // Schema del tenant
  "exp": 1706317200,      // Timestamp de expiración (24 horas)
  "iat": 1706230800,      // Timestamp de emisión
  "iss": "multitenant_api" // Emisor del token
}
```

#### Características del JWT:

- **Duración**: 24 horas desde su emisión
- **Firma**: HMAC SHA-256 (HS256)
- **Validaciones**:
  - Expiración del token
  - Existencia del usuario
  - Pertenencia al tenant correcto
  - Integridad de la firma

#### Manejo de Errores JWT:

```json
# Token Expirado - 401 Unauthorized
{
    "error": "Token expirado"
}

# Token Inválido - 401 Unauthorized
{
    "error": "Token inválido"
}

# Usuario No Encontrado - 401 Unauthorized
{
    "error": "Usuario no encontrado"
}
```

#### Renovación de Token:

Para mantener la sesión activa, se recomienda:
1. Verificar la expiración del token actual
2. Si está próximo a expirar (ej: menos de 1 hora), realizar una nueva autenticación
3. Actualizar el token en el cliente

### Tenants

#### Listar Tenants
```http
GET /api/tenants

# Response 200 OK
{
    "data": [
        {
            "id": 1,
            "name": "Empresa A",
            "schema_name": "tenant_1",
            "inserted_at": "2024-01-26T..."
        }
    ]
}
```

#### Crear Tenant
```http
POST /api/tenants
Content-Type: application/json

# Request
{
    "tenant": {
        "name": "Empresa A",
        "schema_name": "tenant_1"
    }
}

# Response 201 Created
{
    "data": {
        "id": 1,
        "name": "Empresa A",
        "schema_name": "tenant_1",
        "inserted_at": "2024-01-26T..."
    }
}

# Response 422 Unprocessable Entity
{
    "errors": {
        "schema_name": ["ya está en uso"],
        "name": ["no puede estar vacío"]
    }
}
```

### Usuarios

#### Listar Usuarios
```http
GET /api/users
Authorization: Bearer <token>

# Response 200 OK
{
    "data": [
        {
            "id": 1,
            "email": "usuario@ejemplo.com",
            "roles": ["admin"],
            "inserted_at": "2024-01-26T..."
        }
    ]
}
```

#### Obtener Usuario
```http
GET /api/users/:id
Authorization: Bearer <token>

# Response 200 OK
{
    "data": {
        "id": 1,
        "email": "usuario@ejemplo.com",
        "roles": ["admin"],
        "inserted_at": "2024-01-26T..."
    }
}

# Response 404 Not Found
{
    "error": "Usuario no encontrado"
}
```

#### Crear Usuario
```http
POST /api/users
Authorization: Bearer <token>
Content-Type: application/json

# Request
{
    "user": {
        "email": "nuevo@ejemplo.com",
        "password": "password123",
        "role_ids": [1]
    }
}

# Response 201 Created
{
    "data": {
        "id": 1,
        "email": "nuevo@ejemplo.com",
        "roles": ["usuario"]
    }
}
```

#### Actualizar Usuario
```http
PUT /api/users/:id
Authorization: Bearer <token>
Content-Type: application/json

# Request
{
    "user": {
        "email": "actualizado@ejemplo.com",
        "role_ids": [1, 2]
    }
}

# Response 200 OK
{
    "data": {
        "id": 1,
        "email": "actualizado@ejemplo.com",
        "roles": ["admin", "usuario"]
    }
}
```

#### Eliminar Usuario
```http
DELETE /api/users/:id
Authorization: Bearer <token>

# Response 204 No Content
```

### Roles

#### Listar Roles
```http
GET /api/roles
Authorization: Bearer <token>

# Response 200 OK
{
    "data": [
        {
            "id": 1,
            "name": "admin",
            "permissions": ["create_users", "edit_users"]
        },
        {
            "id": 2,
            "name": "usuario",
            "permissions": ["view_users"]
        }
    ]
}
```

#### Obtener Rol
```http
GET /api/roles/:id
Authorization: Bearer <token>

# Response 200 OK
{
    "data": {
        "id": 1,
        "name": "admin",
        "permissions": ["create_users", "edit_users"]
    }
}
```

#### Crear Rol
```http
POST /api/roles
Authorization: Bearer <token>
Content-Type: application/json

# Request
{
    "role": {
        "name": "editor",
        "permission_ids": [1, 2, 3]
    }
}

# Response 201 Created
{
    "data": {
        "id": 3,
        "name": "editor",
        "permissions": ["edit_users", "view_users", "delete_users"]
    }
}
```

#### Actualizar Rol
```http
PUT /api/roles/:id
Authorization: Bearer <token>
Content-Type: application/json

# Request
{
    "role": {
        "name": "super_editor",
        "permission_ids": [1, 2, 3, 4]
    }
}

# Response 200 OK
{
    "data": {
        "id": 3,
        "name": "super_editor",
        "permissions": ["edit_users", "view_users", "delete_users", "create_users"]
    }
}
```

#### Eliminar Rol
```http
DELETE /api/roles/:id
Authorization: Bearer <token>

# Response 204 No Content
```

### Permisos

#### Listar Permisos
```http
GET /api/permissions
Authorization: Bearer <token>

# Response 200 OK
{
    "data": [
        {
            "id": 1,
            "name": "create_users",
            "description": "Permite crear usuarios"
        },
        {
            "id": 2,
            "name": "edit_users",
            "description": "Permite editar usuarios"
        }
    ]
}
```

#### Obtener Permiso
```http
GET /api/permissions/:id
Authorization: Bearer <token>

# Response 200 OK
{
    "data": {
        "id": 1,
        "name": "create_users",
        "description": "Permite crear usuarios"
    }
}
```

### Roles y Permisos

#### Asignar Permisos a Rol
```http
POST /api/roles/:role_id/permissions
Authorization: Bearer <token>
Content-Type: application/json

# Request
{
    "permission_ids": [1, 2, 3]
}

# Response 200 OK
{
    "data": {
        "id": 1,
        "name": "admin",
        "permissions": [
            "create_users",
            "edit_users",
            "delete_users"
        ]
    }
}
```

### Códigos de Estado HTTP

- `200 OK` - Petición exitosa
- `201 Created` - Recurso creado exitosamente
- `204 No Content` - Petición exitosa sin contenido (ej: después de DELETE)
- `400 Bad Request` - Error en la petición del cliente
- `401 Unauthorized` - No autenticado o token inválido
- `403 Forbidden` - No tiene permisos para realizar la acción
- `404 Not Found` - Recurso no encontrado
- `422 Unprocessable Entity` - Datos de entrada inválidos

### Headers Requeridos

Para endpoints autenticados:
```http
Authorization: Bearer <token>
Content-Type: application/json
Accept: application/json
```

Para endpoints que requieren tenant (excepto /api/tenants):
```http
X-Tenant-ID: tenant_1
```

> **Nota sobre Multitenancy**: El tenant se puede especificar de dos formas:
> 1. Usando el header `X-Tenant-ID` con el schema_name del tenant
> 2. A través del subdominio (ej: tenant1.ejemplo.com)
>
> Si se proporcionan ambos, el header tiene prioridad sobre el subdominio.

## 🔐 Autenticación y Autorización

### Autenticación

El sistema utiliza JWT (JSON Web Tokens) para la autenticación. Cada request debe incluir el header:

```http
Authorization: Bearer <token>
```

### JSON Web Tokens (JWT)

Los tokens JWT contienen la siguiente información:

```json
{
  "sub": "1",              // ID del usuario
  "tenant": "tenant_1",    // Schema del tenant
  "exp": 1706317200,      // Timestamp de expiración (24 horas)
  "iat": 1706230800,      // Timestamp de emisión
  "iss": "multitenant_api" // Emisor del token
}
```

#### Características del JWT:

- **Duración**: 24 horas desde su emisión
- **Firma**: HMAC SHA-256 (HS256)
- **Validaciones**:
  - Expiración del token
  - Existencia del usuario
  - Pertenencia al tenant correcto
  - Integridad de la firma

#### Manejo de Errores JWT:

```json
# Token Expirado - 401 Unauthorized
{
    "error": "Token expirado"
}

# Token Inválido - 401 Unauthorized
{
    "error": "Token inválido"
}

# Usuario No Encontrado - 401 Unauthorized
{
    "error": "Usuario no encontrado"
}
```

#### Renovación de Token:

Para mantener la sesión activa, se recomienda:
1. Verificar la expiración del token actual
2. Si está próximo a expirar (ej: menos de 1 hora), realizar una nueva autenticación
3. Actualizar el token en el cliente

### Roles Predefinidos

1. **Administrador**
   - Gestión completa de usuarios
   - Gestión de roles y permisos
   - Configuración del tenant

2. **Usuario**
   - Acceso limitado según permisos asignados
   - Sin acceso a funciones administrativas

## 🧪 Testing

Para ejecutar las pruebas del proyecto:

```bash
mix test
```

Para ejecutar las pruebas con cobertura:

```bash
mix test --cover
```

## 🔧 Configuración

La configuración del proyecto se maneja principalmente a través de los archivos en el directorio `config/`. No es necesario configurar variables de entorno para desarrollo local.

### Configuración por Ambiente

- `config/dev.exs` - Configuración de desarrollo
- `config/test.exs` - Configuración de pruebas
- `config/prod.exs` - Configuración de producción

### Configuración de JWT

En desarrollo, la configuración de JWT se encuentra en `config/config.exs`:

```elixir
config :multitenant_api, MultitenantApi.Guardian,
  issuer: "multitenant_api",
  secret_key: "YOUR_SECRET_KEY_HERE" # Cambia esto en producción
```

Para producción, se recomienda configurar las siguientes variables de entorno:

```bash
DATABASE_URL=ecto://user:pass@host/database
SECRET_KEY_BASE=your_secret_key
GUARDIAN_SECRET_KEY=your_guardian_secret # Clave para firmar JWTs
```

> **⚠️ Importante**: Nunca compartas o expongas las claves secretas. En producción, usa variables de entorno y claves seguras generadas aleatoriamente.

### Configuración de Tenant

Cada tenant requiere:
- Nombre único
- Esquema de base de datos dedicado
- Al menos un usuario administrador