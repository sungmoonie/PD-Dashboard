# PD-Dashboard — reproducible runtime image
# Build:  docker compose build
# Run:    docker compose up

FROM mambaorg/micromamba:1.5.10-jammy

LABEL org.opencontainers.image.title="PD-Dashboard"
LABEL org.opencontainers.image.description="Parkinson's Motor Assessment Dashboard"
LABEL org.opencontainers.image.version="1.0.0"

USER root
WORKDIR /app

# OS tools for DB ingest + healthcheck
RUN apt-get update \
    && apt-get install -y --no-install-recommends sqlite3 \
    && rm -rf /var/lib/apt/lists/*

# ── Conda environment (locked via environment.yml) ──
COPY environment.yml /tmp/environment.yml
RUN micromamba env create -f /tmp/environment.yml -y \
    && micromamba clean -a -y

ENV MAMBA_DEFAULT_ENV=pd-dashboard
ENV MAMBA_ROOT_PREFIX=/opt/conda
ENV PATH="/opt/conda/envs/pd-dashboard/bin:${PATH}"
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

# ── Application code ──
COPY . /app

RUN chmod +x /app/docker/entrypoint.sh /app/docker/verify_runtime.sh

EXPOSE 8050

HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
    CMD /app/docker/verify_runtime.sh health

ENTRYPOINT ["/app/docker/entrypoint.sh"]
CMD ["dashboard"]
