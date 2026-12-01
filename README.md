---
Autor: Javier Beteta Lluna
Fecha: 2026-07-20
Keywords: ASGBD, MySQL, Docker, laboratorio, copias de seguridad, backup, restauración, PITR
Módulo: 0377 - Administración de Sistemas Gestores de Bases de Datos
Unidad: UP3 - Copias de seguridad y recuperación
Tema: 05 - Copias de seguridad
---

# Laboratorio Docker — Copias de seguridad MySQL 8.4

## Objetivo didáctico

Este laboratorio proporciona un **entorno reproducible para realizar prácticas de copias de seguridad, restauración y recuperación en un punto en el tiempo (PITR)** con MySQL 8.4 LTS.

Al completarlo, el alumnado será capaz de:

1. Arrancar un contenedor MySQL con persistencia de datos y directorio compartido para copias.
2. Generar copias lógicas completas con `mysqldump`.
3. Restaurar una base de datos desde una copia lógica.
4. Utilizar el registro binario (binary log) para recuperación incremental.
5. Recuperar una base de datos a un punto en el tiempo anterior a un error.
6. Verificar la integridad de los datos restaurados mediante consultas SQL.
7. Documentar el procedimiento de limpieza del entorno.

## Vinculación curricular

| RA | Tipo | Criterios de evaluación |
|---|---|---|
| RA4 — Automatiza tareas de administración del gestor describiéndolas y utilizando guiones de sentencias. | Principal | a) Se ha valorado la importancia de automatizar las tareas administrativas.<br>b) Se han descrito los métodos de ejecución de guiones de sentencias.<br>c) Se han identificado las herramientas disponibles para redactar guiones de sentencias.<br>d) Se han definido y utilizado guiones de sentencias para automatizar tareas administrativas.<br>h) Se han adoptado medidas para mantener la integridad y consistencia de la información. |
| RA6 — Gestiona la disponibilidad del sistema gestor de bases de datos mediante técnicas de distribución y replicación. | Relacionado | Contexto: disponibilidad y recuperación. |

## Requisitos

- Docker Desktop o Docker Engine
- Docker Compose (plugin `docker compose`)
- Arquitectura `amd64` o emulación `linux/amd64`

## Descargar y regenerar el ZIP

La práctica ofrece `../lab.zip` como descarga. Para regenerarlo tras actualizar el laboratorio, ejecuta desde `docs/Tema05/` (requiere la utilidad `zip`):

```bash
rm -f lab.zip
zip -r lab.zip lab -x 'lab/.env' 'lab/backups/*' 'lab/backups/.*' 'lab/.DS_Store' 'lab/**/.DS_Store'
zip lab.zip lab/backups/.gitkeep
```

El archivo mantiene la carpeta `lab/` en su raíz, conserva `.env.example` y el directorio para las copias. No incluye `.env` ni copias, registros u otros resultados guardados en `lab/backups/`. No distribuyas el ZIP si contiene credenciales locales.

## Preparación

### Windows — PowerShell

```powershell
Copy-Item .env.example .env
```

### Linux/macOS — Bash

```bash
cp .env.example .env
```

O, alternativamente, usar el archivo de ejemplo directamente:

```bash
docker compose --env-file .env.example up -d
```

> `.env` está incluido en `.gitignore` del repositorio, por lo que las credenciales modificadas nunca se versionan.

## Arranque

```bash
docker compose up -d
```

Espera a que el servicio esté `healthy`:

```bash
docker compose ps
```

La salida debe mostrar el estado `healthy` en la columna `STATUS`.

## Comprobación de la inicialización

```bash
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "SHOW DATABASES;"
```

Debe aparecer la base de datos `backup_lab`.

```bash
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "USE backup_lab; SHOW TABLES;"
```

Deben aparecer las tablas `clientes`, `productos` y `pedidos`.

## Realizar una copia de seguridad

Las copias se almacenan en el directorio `./backups`, montado como `/backups` dentro del contenedor.

```bash
docker compose exec mysql-server mysqldump -u root -p"${MYSQL_ROOT_PASSWORD}" --databases backup_lab > backups/backup_completo.sql
```

Verificar que el fichero se ha creado y no está vacío:

```bash
ls -lh backups/
head -20 backups/backup_completo.sql
```

## Restaurar una copia de seguridad

```bash
# Primero, simular un fallo eliminando la base de datos
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "DROP DATABASE backup_lab;"

# Restaurar desde la copia
docker compose exec -T mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" < backups/backup_completo.sql

# Verificar
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "USE backup_lab; SELECT COUNT(*) FROM clientes;"
```

## Recuperación en un punto en el tiempo (PITR)

El registro binario está habilitado por defecto en MySQL 8.4. Consulta los archivos binlog disponibles:

```bash
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "SHOW BINARY LOGS;"
```

Para recuperar a un punto anterior a un cambio no deseado:

1. Identifica el archivo y la posición del evento no deseado consultando el binlog:

   ```bash
   docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" \
     -e "SHOW BINLOG EVENTS IN 'binlog.NNNNNN'"
   ```

2. Restaura la copia completa.
3. Aplica el registro binario hasta la posición anterior al evento usando `mysqlbinlog` con `--read-from-remote-server` desde el contenedor cliente:

   ```bash
   docker compose exec mysql-client mysqlbinlog \
     --host=mysql-server -u root -p"${MYSQL_ROOT_PASSWORD}" \
     --read-from-remote-server \
     --stop-position=POSICION \
     binlog.NNNNNN | docker compose exec -T mysql-server \
     mysql -u root -p"${MYSQL_ROOT_PASSWORD}"
   ```

Sustituye `binlog.NNNNNN` y `POSICION` por los valores obtenidos en el paso 1.

## Persistencia de datos

Para verificar que los datos persisten tras reiniciar el contenedor:

```bash
docker compose down
docker compose up -d
docker compose exec mysql-server mysql -u root -p"${MYSQL_ROOT_PASSWORD}" -e "USE backup_lab; SELECT COUNT(*) FROM clientes;"
```

Los datos deben seguir presentes porque el volumen `mysql-data` persiste.

## Limpieza

Para eliminar contenedores, red y **volumen de datos**:

```bash
docker compose down -v
```

> **IMPORTANTE**: `-v` elimina el volumen `mysql-data`. Sin `-v`, el volumen persiste y los datos están disponibles al volver a arrancar.

## Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `docker compose up` falla con error de puerto | Puerto 3307 ocupado | Cambia `MYSQL_HOST_PORT` en `.env` o usa `--env-file` |
| El contenedor no pasa a `healthy` | Inicialización lenta (emulación QEMU, hardware lento) | Aumenta `start_period` en `compose.yaml` |
| `mysqldump: command not found` | El comando se ejecuta desde el host, no desde el contenedor | Usa `docker compose exec mysql-server mysqldump ...` |
| Error `Can't connect to MySQL server` | MySQL no está listo | Ejecuta `docker compose ps` y espera a `healthy` |
| Las contraseñas con caracteres especiales fallan | El entrypoint interpola en SQL | Usa solo letras, números y signos básicos |
