# selmag-database · Capa de datos

Modelo de datos de **SELMAG** en **PostgreSQL 16**.

## Organización del código

```
selmag-database/
├── init.sql              # Tablas, restricciones, índices y datos iniciales (versión 001)
├── migraciones/
│   └── 002_cuentas_y_pedidos.sql  # E4: contraseñas, roles, datos de pedido y más productos
├── pruebas/
│   └── verificar.sql     # Pruebas: tablas, datos y restricciones CHECK/UNIQUE
└── azure-pipelines.yml   # CI/CD: Validar → Publicar en vm-selmag
```

## Tablas

`categorias`, `marcas`, `productos`, `clientes`, `pedidos` y `detalle_pedido`.

## Migraciones

`init.sql` solo se ejecuta cuando la base está vacía. Los cambios posteriores van en `migraciones/`, numerados en orden. Cada migración se puede ejecutar varias veces sin error (`IF NOT EXISTS`, `ON CONFLICT DO NOTHING`), así que el pipeline las aplica en cada despliegue **sin borrar datos**.

Usuario administrador inicial (migración 002): `admin@selmag.pe` / `Admin2026!`. Cámbialo antes de usar la tienda con clientes reales.

## Pipeline

1. **Validar**: crea un PostgreSQL 16 vacío en un contenedor, carga `init.sql`, aplica las migraciones dos veces y ejecuta `pruebas/verificar.sql`. Si una tabla falta o una restricción no funciona, el pipeline falla.
2. **Publicar**: copia `init.sql` y `migraciones/` a `/opt/selmag/database/` en vm-selmag y aplica las migraciones a la base de producción.

PostgreSQL ejecuta `init.sql` solo cuando el volumen `pgdata` está vacío (primera instalación), así que publicar nunca borra los datos de producción.

Este mismo `init.sql` lo usa el pipeline de `selmag-backend` para sus pruebas de integración.

## Imagen Docker

`Dockerfile` genera la imagen `selmagclinton.azurecr.io/selmag-database`: PostgreSQL 16 con `init.sql` (solo se ejecuta con el disco vacío) y las migraciones. El pipeline la sube a Azure Container Registry y Kubernetes la descarga desde ahí.
