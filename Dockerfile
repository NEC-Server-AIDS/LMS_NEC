# ─── Build Stage ──────────────────────────────────────────────────────────────
FROM node:20-bookworm AS builder

# Set working directory
WORKDIR /app

# Install pnpm globally
RUN npm install -g pnpm

# Copy package configuration
COPY package.json pnpm-lock.yaml* ./

# Install all dependencies (development + production)
RUN pnpm install

# Copy source files
COPY . .

# Build the frontend (dist/spa) and production backend (dist/server)
RUN pnpm build

# ─── Production Stage ─────────────────────────────────────────────────────────
FROM node:20-bookworm-slim AS runner

# Install system compilers and interpreters to support the LMS coding execution engine
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    gcc \
    g++ \
    default-jdk-headless \
    bash \
    && rm -rf /var/lib/apt/lists/*

# Set production environment
ENV NODE_ENV=production
WORKDIR /app

# Install pnpm globally
RUN npm install -g pnpm

# Copy package.json to the runner
COPY package.json ./

# Install only production dependencies
RUN pnpm install --prod

# Copy compiled bundles from builder stage
COPY --from=builder /app/dist ./dist
# Copy public assets and index.html if needed by Express
COPY --from=builder /app/public ./public
COPY --from=builder /app/index.html ./index.html
# Copy seed scripts, db_exports and tools for database seeding/maintenance
COPY --from=builder /app/scripts ./scripts
COPY --from=builder /app/db_export ./db_export

# Expose server port
EXPOSE 8080

# Command to run the production app
CMD ["node", "dist/server/node-build.mjs"]
