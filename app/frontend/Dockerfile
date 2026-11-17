
# Use the official Nginx image
FROM nginx:stable-alpine

# Update Alpine packages to receive available security fixes
RUN apk upgrade --no-cache

# Default backend hostname for local Docker testing
ENV BACKEND_HOST=incident-backend

# Copy frontend files into Nginx's web directory
COPY index.html style.css app.js /usr/share/nginx/html/

# Copy Nginx configuration template
COPY nginx.conf.template /etc/nginx/templates/default.conf.template

# Nginx listens on port 80
EXPOSE 80
