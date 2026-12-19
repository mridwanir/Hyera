# HYERA Gateway gateway-v0.4.0 (design v0.1 §8, v0.3 §3, v0.4 §6)
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
 && useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin gateway \
 && mkdir -p /data/uploads && chown 10001 /data/uploads && chmod 700 /data/uploads

COPY gateway ./gateway

USER 10001
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD ["python", "-c", "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8080/api/v1/health', timeout=4).status == 200 else 1)"]

# Dua listener satu proses: 8080 publik (lewat Tailscale Serve) dan 8081 internal
# untuk n8n di hyera-net. 8081 sengaja tidak di-EXPOSE atau dipublikasikan.
CMD ["python", "-m", "gateway", "serve"]
