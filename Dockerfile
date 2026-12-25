FROM node:24-trixie-slim AS builder

WORKDIR /opt/app

# git is needed to fetch pegascape and the blessed dependency
RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Fetch a pinned pegascape revision for reproducible builds
ARG PEGASCAPE_REF=a6b75db34d876ae07a05b3eb6b82d2387670906b
RUN git clone https://github.com/Ramzus/pegascape.git . \
    && git checkout --quiet "${PEGASCAPE_REF}" \
    && rm -rf .git

# Replace pegascape's manifests with the security-updated ones
COPY deps/package.json deps/package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund && npm cache clean --force

# Copy startup and health check scripts
COPY pegascape.sh healthcheck.sh node-compat.js /opt/app/
RUN chmod +x /opt/app/pegascape.sh /opt/app/healthcheck.sh

FROM node:24-trixie-slim

LABEL maintainer="marcel@marquez.fr"
LABEL description="Pegascape Docker container for Nintendo Switch deja-vu exploit"
LABEL version="1.1"

# Apply OS security patches, add an init process, and drop unused package managers
RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends tini \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /usr/local/lib/node_modules /opt/yarn* \
        /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
        /usr/local/bin/yarn /usr/local/bin/yarnpkg

# Create non-root user for security
RUN groupadd -r pegascape && useradd --no-log-init -r -g pegascape pegascape

WORKDIR /opt/app

# Copy application from builder stage (the app writes into its own directory)
COPY --from=builder --chown=pegascape:pegascape /opt/app ./
RUN chown pegascape:pegascape /opt/app

# Environment variables
ARG HOST_IP=192.168.1.100
ENV HOST_IP=${HOST_IP}
ENV NODE_ENV=production

# Expose required ports
EXPOSE 80
EXPOSE 53/udp
EXPOSE 8100

# Add health check using custom script
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD ./healthcheck.sh

# Switch to non-root user
USER pegascape

# tini forwards signals so the container stops cleanly
ENTRYPOINT ["/usr/bin/tini", "--", "./pegascape.sh"]