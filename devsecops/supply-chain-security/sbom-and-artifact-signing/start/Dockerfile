# Reasonably hardened already — this exercise isn't about Dockerfile
# hardening (see the container-security demo for that); it's about what
# happens AFTER a good image is built: does anyone know what's inside it,
# and can anyone prove where it actually came from?
FROM python:3.12.5-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py .
RUN useradd --create-home appuser
USER appuser
CMD ["python", "app.py"]
