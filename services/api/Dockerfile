# syntax=docker/dockerfile:1
# Build context is services/ (docker build -f services/api/Dockerfile services)

FROM rust:1.88-bookworm AS builder

WORKDIR /app/api

COPY core /app/core
COPY api/Cargo.toml api/Cargo.lock ./
RUN mkdir src \
    && printf 'fn main() {}\n' > src/main.rs \
    && cargo build --release --locked \
    && rm -rf src

COPY api/src ./src
COPY api/migrations ./migrations
RUN cargo build --release --locked

FROM debian:bookworm-slim AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 websachat \
    && useradd --system --uid 10001 --gid websachat --home-dir /nonexistent --shell /usr/sbin/nologin websachat

COPY --from=builder /app/api/target/release/websachat-api /usr/local/bin/websachat-api

ENV BIND_ADDR=0.0.0.0:8080 \
    RUST_LOG=websachat_api=info

USER 10001:10001
EXPOSE 8080
STOPSIGNAL SIGTERM

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD curl --fail --silent --show-error http://127.0.0.1:8080/health || exit 1

ENTRYPOINT ["/usr/local/bin/websachat-api"]
