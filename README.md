# selmag-database · Capa de datos

Modelo de datos de **SELMAG** en **PostgreSQL 16**.

## Organización del código

```
selmag-database/
├── init.sql              # Tablas, restricciones, índices y datos iniciales
├── pruebas/
│   └── verificar.sql     # Pruebas: tablas, datos y restricciones CHECK/UNIQUE
└── azure-pipelines.yml   # CI/CD: Validar → Publicar en vm-selmag
```

## Tablas

`categorias`, `marcas`, `productos`, `clientes`, `pedidos` y `detalle_pedido`.

## Pipeline

1. **Validar**: crea un PostgreSQL 16 vacío en un contenedor, carga `init.sql` y ejecuta `pruebas/verificar.sql`. Si una tabla falta o una restricción no funciona, el pipeline falla.
2. **Publicar**: copia `init.sql` a `/opt/selmag/database/` en vm-selmag.

PostgreSQL ejecuta `init.sql` solo cuando el volumen `pgdata` está vacío (primera instalación), así que publicar nunca borra los datos de producción.

Este mismo `init.sql` lo usa el pipeline de `selmag-backend` para sus pruebas de integración.
