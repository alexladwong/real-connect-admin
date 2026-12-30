FROM python:3.12-slim AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    DJANGO_SETTINGS_MODULE=config.settings.production

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    libmagic1 \
    libgdal-dev \
    gdal-bin \
    libgeos-dev \
    libproj-dev \
    && rm -rf /var/lib/apt/lists/*

COPY requirements/ requirements/
RUN pip install -r requirements/base.txt

COPY . .

# Collect static assets inside the image where the native geospatial
# libraries exist. These are disposable build-only settings; real secrets
# and service URLs are supplied through the Cloud Run environment.
RUN SECRET_KEY="real-connect-static-build-only-key-not-for-runtime-000000000000000000" \
    DATABASE_URL="postgres://build:build@build.invalid:5432/build" \
    REDIS_URL="redis://build.invalid:6379/0" \
    ALLOWED_HOSTS="build.invalid" \
    CORS_ALLOWED_ORIGINS="https://build.invalid" \
    python manage.py collectstatic --noinput

EXPOSE 8000

CMD ["sh", "-c", "uvicorn config.asgi:application --host 0.0.0.0 --port ${PORT:-8000}"]
