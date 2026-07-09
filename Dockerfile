# ==========================
# Stage 1 - Builder
# ==========================
FROM python:3.12-slim-bookworm AS builder

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

WORKDIR /app

# Herramientas necesarias para compilar dependencias
RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        gcc \
        build-essential \
        libc6-dev \
    && rm -rf /var/lib/apt/lists/*


# Copiar dependencias
COPY requirements.txt .


# Actualizar herramientas Python
RUN python -m pip install --upgrade \
    pip \
    "setuptools>=70" \
    wheel


# Instalar paquetes en carpeta temporal
RUN python -m pip install \
    --no-cache-dir \
    --prefix=/install \
    -r requirements.txt


# ==========================
# Stage 2 - Runtime
# ==========================
FROM python:3.12-slim-bookworm


ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1


WORKDIR /app


# Parches de seguridad Debian
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*


# Crear usuario no root
ARG USER_ID=1000
ARG GROUP_ID=1000

RUN groupadd --gid ${GROUP_ID} demo \
    && useradd \
        --uid ${USER_ID} \
        --gid ${GROUP_ID} \
        --create-home \
        --shell /bin/bash \
        demo


# Copiar dependencias instaladas
COPY --from=builder /install /usr/local


# Copiar aplicación
COPY --chown=demo:demo . .


# Ejecutar como usuario normal
USER demo


EXPOSE 8080


CMD ["uvicorn","app.main:app","--proxy-headers","--host","0.0.0.0","--port","8080"]