# Julia 1.12 official image matching Manifest.toml
FROM julia:1.12-bookworm

# Install basic system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -m -u 1000 user
USER user
ENV HOME=/home/user \
    PATH=/home/user/.local/bin:$PATH \
    PORT=8050

WORKDIR /home/user/app

# Copy dependency manifests first for Docker layer caching
COPY --chown=user:user Project.toml Manifest.toml /home/user/app/

# Instantiate and precompile Julia packages
RUN julia --project=/home/user/app -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'

# Copy application source files
COPY --chown=user:user backend.jl plotting.jl app.jl /home/user/app/

EXPOSE 8050

CMD ["julia", "--project=/home/user/app", "app.jl"]
