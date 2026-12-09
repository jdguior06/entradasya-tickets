# =====================================================================
# Imagen Docker de EntradasYa · tickets  (entradas en PDF con QR)
#
#   docker build -t entradasya-tickets .
#   docker run --rm -p 3005:3005 --env-file docker.env -v <carpeta de llaves>:/app/keys:ro entradasya-tickets
#
# Dos etapas: "build" compila con todas las dependencias; la imagen final solo
# lleva lo necesario para ejecutar y corre con un usuario sin privilegios.
# Instrucciones completas en DOCKER.md.
# =====================================================================


# ---------------------------------------------------------------- 1) build
FROM node:22-bookworm-slim AS build
WORKDIR /app

# Primero solo los manifiestos: si no cambian, Docker reutiliza la capa de "npm ci" (build más rápido).
COPY package.json package-lock.json ./
COPY prisma ./prisma
COPY prisma.config.ts ./
RUN npm ci --no-audit --no-fund   # el postinstall genera el cliente de Prisma

COPY . .
RUN npm run build

# ---------------------------------------------------------------- 2) imagen final
FROM node:22-bookworm-slim AS runtime
RUN npm install -g npm@12.2.3 && npm cache clean --force
ENV NODE_ENV=production \
    SERVICE_NAME=tickets \
    PORT=3005 \
    JWT_PUBLIC_KEY_PATH=/app/keys/jwt-public.pem \
    TICKETS_STORAGE_DIR=/app/storage/tickets
WORKDIR /app

COPY --from=build --chown=node:node /app/package.json /app/package-lock.json ./
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
COPY --from=build --chown=node:node /app/prisma ./prisma
COPY --from=build --chown=node:node /app/prisma.config.ts ./
# Carpeta para archivos que guarda el servicio (montar un volumen para que no se pierdan).
RUN mkdir -p /app/storage && chown node:node /app/storage

USER node
EXPOSE 3005

# Docker marca el contenedor como "healthy" cuando GET /health responde 200.
HEALTHCHECK --interval=15s --timeout=3s --start-period=20s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:'+process.env.PORT+'/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

# Al arrancar aplica las migraciones pendientes (MIGRAR=false para saltarlas) y luego inicia el servicio.
CMD ["sh", "-c", "if [ \"${MIGRAR:-true}\" = true ]; then npx prisma migrate deploy; fi; exec node dist/main.js"]
