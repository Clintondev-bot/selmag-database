# Imagen de la CAPA DE DATOS de SELMAG: PostgreSQL 16 con el esquema y datos iniciales.
# La construye el pipeline selmag-database y se guarda en Azure Container Registry.
# init.sql solo se ejecuta la primera vez (cuando el disco de datos está vacío);
# los cambios posteriores se aplican con los scripts de migraciones/.
FROM postgres:16-alpine
ENV TZ=America/Lima
COPY init.sql /docker-entrypoint-initdb.d/01-init.sql
COPY migraciones/ /opt/selmag/migraciones/
EXPOSE 5432
