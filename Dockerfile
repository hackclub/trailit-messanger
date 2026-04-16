# syntax=docker/dockerfile:1

# ---------- base deps layer (shared) ----------
FROM node:20-alpine AS deps
WORKDIR /app

# Install dependencies based on lockfile for reproducible builds
COPY package.json package-lock.json ./
RUN npm ci

# ---------- production image ----------
FROM node:20-alpine AS prod
WORKDIR /app
ENV NODE_ENV=production

# Only keep production deps to reduce image size
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Copy app source
COPY . .

# Express API port (Bolt socket mode does not require inbound HTTP)
EXPOSE 3000

# Optional: basic healthcheck (requires API_KEY to be set for /sendmessage, so we just check port open)
# HEALTHCHECK --interval=30s --timeout=3s CMD nc -z 127.0.0.1 ${API_PORT:-3000} || exit 1

CMD ["node", "app.js"]

# ---------- dev image ----------
FROM node:20-alpine AS dev
WORKDIR /app
ENV NODE_ENV=development

COPY --from=deps /app/node_modules ./node_modules
COPY . .

EXPOSE 3000

# Uses package.json: "dev": "node --watch app.js"
CMD ["npm", "run", "dev"]
