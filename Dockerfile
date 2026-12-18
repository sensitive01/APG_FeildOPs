# syntax=docker/dockerfile:1

# --- Stage 1: Build Flutter Web ---
FROM ghcr.io/cirruslabs/flutter:stable AS builder

WORKDIR /app

# Cache pub dependencies before copying the rest of the source
COPY pubspec.yaml ./
COPY pubspec.loc[k] ./
RUN flutter pub get

COPY . .

# Generate web platform scaffolding if not present (e.g. /web/ is gitignored)
RUN if [ ! -d "web" ]; then flutter create --platforms=web .; fi

ARG SUPABASE_URL=""
ARG SUPABASE_ANON_KEY=""
ARG AADHAAR_AT_REST_KEY=""

RUN if [ -f .env ]; then \
      flutter build web --release --pwa-strategy=none --dart-define-from-file=.env; \
    elif [ -f env.json ]; then \
      flutter build web --release --pwa-strategy=none --dart-define-from-file=env.json; \
    else \
      flutter build web --release --pwa-strategy=none \
        --dart-define=SUPABASE_URL="${SUPABASE_URL}" \
        --dart-define=SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY}" \
        --dart-define=AADHAAR_AT_REST_KEY="${AADHAAR_AT_REST_KEY}"; \
    fi

# --- Stage 2: Serve with Nginx ---
FROM nginx:1.27-alpine AS runtime

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/build/web /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/ >/dev/null 2>&1 || exit 1

CMD ["nginx", "-g", "daemon off;"]
