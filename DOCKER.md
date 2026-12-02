# tickets en Docker

Imagen de **tickets** (entradas en PDF con QR), puerto **3005**. Todavía sin Docker Compose: un contenedor a la vez, que usa lo que corre en tu PC.

Necesita: PostgreSQL (`tickets_db`) en tu PC.

## 1. Construir la imagen

```powershell
docker build -t entradasya-tickets .
```

El `Dockerfile` tiene dos etapas: **build** instala todas las dependencias y compila TypeScript; la imagen final copia solo `dist/`, `node_modules`, `prisma/` y corre con el usuario `node` (sin privilegios). El `.dockerignore` deja fuera `node_modules`, `.env`, llaves y `dist` de tu PC.

## 2. Variables de entorno

```powershell
Copy-Item docker.env.example docker.env
```

`docker.env` es igual que `.env.example`, pero con `host.docker.internal` en lugar de `localhost` (dentro del contenedor, `localhost` es el propio contenedor) y las rutas de las llaves y carpetas dentro de la imagen. `docker.env` no se sube a git.

## 3. Ejecutar

Detén antes el tickets que corre con `dev.ps1` (o con `npm run start:dev`): usan el mismo puerto.

```powershell
docker run -d --name tickets -p 3005:3005 --env-file docker.env -v "D:\Diplomado-2026\tickect-ya\keys:/app/keys:ro" -v entradasya-tickets-pdf:/app/storage entradasya-tickets
```

- `-d`: en segundo plano · `--name tickets`: nombre del contenedor · `-p 3005:3005`: publica el puerto en tu PC.
- `--env-file docker.env`: las variables del paso 2.
- `-v …\keys:/app/keys:ro`: monta las llaves JWT de tu PC (la carpeta `keys` del monorepo) dentro del contenedor, solo lectura. Nunca se copian a la imagen.
- `-v entradasya-tickets-pdf:/app/storage`: volumen de Docker para los PDF de las entradas.

Al arrancar, el contenedor aplica las migraciones pendientes (`prisma migrate deploy`) y después inicia el servicio. Si la base ya está migrada no hace nada. Para saltarlo: `-e MIGRAR=false`.

## 4. Comprobar

```powershell
docker ps                                  # STATUS: Up … (healthy)
docker logs -f tickets                         # logs del servicio (Ctrl+C para salir)
curl.exe http://localhost:3005/health
```

## 5. Detener y borrar

```powershell
docker stop tickets
docker rm tickets
```

> En Linux (sin Docker Desktop) agrega `--add-host=host.docker.internal:host-gateway` al `docker run`.
