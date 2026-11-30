# Registry and tag of the Python base image. The defaults pull python:3.12-slim from Docker Hub.
# A build system can pass a Docker Hub mirror, e.g. --build-arg DOCKERHUB_REGISTRY=<mirror>/docker-hub
ARG DOCKERHUB_REGISTRY=docker.io
ARG BASE_IMAGE_TAG=3.12-slim

# Build stage - includes build tools and compiles dependencies
FROM ${DOCKERHUB_REGISTRY}/library/python:${BASE_IMAGE_TAG} AS builder

# Set build environment variables
ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONDONTWRITEBYTECODE=1

# Install build dependencies
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        gcc \
        g++ \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# Create virtual environment to isolate dependencies
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Copy requirements and install dependencies directly
COPY requirements.txt requirements-dev.txt ./
RUN pip install --upgrade pip setuptools wheel && pip install -r requirements-dev.txt

# Production stage - minimal runtime image
FROM ${DOCKERHUB_REGISTRY}/library/python:${BASE_IMAGE_TAG} AS runtime

# Set runtime environment variables
ENV LC_ALL=C.UTF-8 \
    LANG=C.UTF-8 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

# Install only runtime dependencies (no build tools!)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        netcat-openbsd \
    && apt-get upgrade -y \
    && apt-get autoremove -y \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Copy the virtual environment from builder stage
COPY --from=builder /opt/venv /opt/venv

# Set working directory
WORKDIR /app

# Copy entrypoint script and make executable
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Copy application code
COPY . .
