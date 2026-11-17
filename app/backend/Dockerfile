
# Stage 1: Build dependencies
FROM python:3.14-slim AS builder

WORKDIR /build

# Create an isolated Python environment
RUN python -m venv /opt/venv

# Upgrade Python packaging tools
RUN /opt/venv/bin/python -m pip install --no-cache-dir \
    --upgrade pip==26.3 wheel==0.46.2

ENV PATH="/opt/venv/bin:$PATH"

# Install application dependencies
COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Check dependency compatibility
RUN pip check


# Stage 2: Production runtime
FROM python:3.14-slim AS runtime

# Apply Debian security updates
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# Remove unused system pip; the application uses its virtual environment
RUN rm -rf /usr/local/lib/python3.14/site-packages/pip \
    /usr/local/lib/python3.14/site-packages/pip-*.dist-info \
    /usr/local/bin/pip \
    /usr/local/bin/pip3 \
    /usr/local/bin/pip3.14

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PATH="/opt/venv/bin:$PATH"

# Create a non-root application user
RUN useradd --create-home appuser

# Copy the installed environment from the builder
COPY --from=builder /opt/venv /opt/venv

# Remove pip because it is only needed during the build
RUN rm -rf /opt/venv/lib/python3.14/site-packages/pip \
    /opt/venv/lib/python3.14/site-packages/pip-*.dist-info \
    /opt/venv/bin/pip \
    /opt/venv/bin/pip3 \
    /opt/venv/bin/pip3.14

# Copy application files
COPY --chown=appuser:appuser app.py db.py s3.py schema.sql ./

# Run as a non-root user
USER appuser

EXPOSE 5000

# Start the Flask application using Gunicorn
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--access-logfile", "-", "--error-logfile", "-", "app:app"]
