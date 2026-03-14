#!/bin/bash

# Nginx Installation and Configuration Script
# Author: Lab-4 Setup
# Description: Install and configure nginx to serve web content

set -e  # Exit on any error

echo "=== Starting Nginx Installation and Configuration ==="

# Check if running as root or with sudo
if [ "$EUID" -ne 0 ]; then
    echo "This script requires root privileges. Please run with sudo."
    exit 1
fi

# Update package list
echo "Updating package list..."
apt update

# Install nginx
echo "Installing nginx..."
apt install -y nginx

# Create backup of default nginx config
echo "Creating backup of default nginx configuration..."
cp /etc/nginx/sites-available/default /etc/nginx/sites-available/default.backup

# Get the current directory to find the web files
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEB_DIR="$(dirname "$SCRIPT_DIR")/web"

echo "Web directory: $WEB_DIR"

# Create nginx site configuration
echo "Configuring nginx virtual host..."
cat > /etc/nginx/sites-available/lab4-game << EOF
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    root $WEB_DIR;
    index index.html;

    server_name _;

    location / {
        try_files \$uri \$uri/ =404;
        # Add headers for better performance
        add_header Cache-Control "public, max-age=3600";
    }

    # Security headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";

    # Enable gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/xml+rss application/json;
}
EOF

# Remove default site and enable our site
echo "Enabling lab4-game site..."
rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/lab4-game /etc/nginx/sites-enabled/

# Test nginx configuration
echo "Testing nginx configuration..."
nginx -t

# Create web directory if it doesn't exist
mkdir -p "$WEB_DIR"

# Set proper permissions
echo "Setting proper permissions..."
chown -R www-data:www-data "$WEB_DIR"
chmod -R 755 "$WEB_DIR"

# Start and enable nginx
echo "Starting nginx service..."
systemctl enable nginx
systemctl restart nginx

# Check if nginx is running
if systemctl is-active --quiet nginx; then
    echo "✅ Nginx is running successfully!"
else
    echo "❌ Failed to start nginx"
    exit 1
fi

# Show nginx status
echo "Nginx status:"
systemctl status nginx --no-pager -l

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "=== Installation Complete ==="
echo "🎮 Web game is now accessible at:"
echo "   http://localhost/"
echo "   http://$SERVER_IP/"
echo ""
echo "📁 Web files location: $WEB_DIR"
echo "⚙️  Nginx config: /etc/nginx/sites-available/lab4-game"
echo ""
echo "To view nginx logs:"
echo "   sudo tail -f /var/log/nginx/access.log"
echo "   sudo tail -f /var/log/nginx/error.log"

exit 0