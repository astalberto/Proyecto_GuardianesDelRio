# Imagen de la API para Render (TESTING_DEPLOYMENT.md §4). Se construye desde backend/:
#   docker build -t guardianes-api .
#   docker run -p 8000:8000 guardianes-api
# Render inyecta PORT; en local se usa 8000.
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /srv

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY app ./app

# Sin privilegios de root dentro del contenedor.
RUN useradd --create-home --uid 10001 api
USER api

EXPOSE 8000
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
