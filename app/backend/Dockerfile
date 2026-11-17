
# Stage 1: Build dependencies
FROM python:3.14-slim AS builder

WORKDIR /build

# Create an isolated Python environment
RUN python -m venv /opt/venv

# Upgrade pip inside the virtual environment
RUN /opt/venv/bin/python -m pip install --no-cache-dir --upgrade pip==26.3 setuptools==78.1.1

ENV PATH="/opt/venv/bin:$PATH"

# Install application dependencies
COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt


# Stage 2: Production runtime
FROM python:3.14-slim AS runtime

# Apply Debian security updates
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# Upgrade system-level pip
RUN python -m pip install --no-cache-dir --upgrade pip==26.3 setuptools==78.1.1

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PATH="/opt/venv/bin:$PATH"

# Create a non-root application user
RUN useradd --create-home appuser

# Copy only the installed environment from the builder
COPY --from=builder /opt/venv /opt/venv

# Copy application files
COPY --chown=appuser:appuser app.py db.py s3.py schema.sql ./

# Run as a non-root user
USER appuser

EXPOSE 5000

# Start the Flask application using Gunicorn
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--access-logfile", "-", "--error-logfile", "-", "app:app"]
