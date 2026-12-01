# Rendered by entrypoint.sh for ASTRO_MODE=static
worker_processes 1;
pid /tmp/nginx.pid;
error_log /dev/stderr warn;
user nginx;

events { worker_connections 1024; }

http {
  include /etc/nginx/mime.types;
  default_type application/octet-stream;
  access_log /dev/stdout;
  sendfile on;
  server_tokens off;
  client_body_temp_path /tmp/nginx-body;
  proxy_temp_path /tmp/nginx-proxy;
  fastcgi_temp_path /tmp/nginx-fastcgi;
  uwsgi_temp_path /tmp/nginx-uwsgi;
  scgi_temp_path /tmp/nginx-scgi;

  gzip on;
  gzip_min_length 1000;
  gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/rss+xml image/svg+xml;

  server {
    listen 4321;
    listen [::]:4321;
    server_name _;
    root __ROOT__;
    index index.html;
    absolute_redirect off;

    # hashed build assets never change
    location /_astro/ {
      add_header Cache-Control "public, max-age=31536000, immutable";
      try_files $uri =404;
    }

    location / {
      try_files $uri $uri/index.html $uri.html =404;
    }

    error_page 404 /404.html;
  }
}
