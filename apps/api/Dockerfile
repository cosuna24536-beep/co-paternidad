FROM node:22-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
COPY package*.json ./
RUN npm ci --omit=dev
COPY dist ./dist
COPY src/migrations ./dist/migrations

# Asegurar directorios para uploads con permisos para el usuario node
RUN mkdir -p /app/uploads && chown -R node:node /app/uploads

USER node
EXPOSE 8080
CMD ["node", "dist/server.js"]
