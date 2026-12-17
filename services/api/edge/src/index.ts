import { DurableObject } from "cloudflare:workers";

interface Env {
  API_CONTAINER: DurableObjectNamespace<ApiContainer>;
  API_RATE_LIMITER: RateLimit;
  DATABASE_URL: string;
  SUPABASE_URL: string;
  SUPABASE_JWT_AUDIENCE: string;
  CORS_ALLOWED_ORIGIN: string;
  // Worker secrets/vars forwarded to the container; absent means media storage is off.
  R2_ACCOUNT_ID?: string;
  R2_ACCESS_KEY_ID?: string;
  R2_SECRET_ACCESS_KEY?: string;
  R2_BUCKET_NAME?: string;
  R2_ENDPOINT?: string;
  R2_REGION?: string;
}

const R2_ENV_KEYS = [
  "R2_ACCOUNT_ID",
  "R2_ACCESS_KEY_ID",
  "R2_SECRET_ACCESS_KEY",
  "R2_BUCKET_NAME",
  "R2_ENDPOINT",
  "R2_REGION",
] as const;

function containerR2Env(env: Env): Record<string, string> {
  const endpoint = env.R2_ENDPOINT || env.R2_ACCOUNT_ID;
  if (!endpoint || !env.R2_ACCESS_KEY_ID || !env.R2_SECRET_ACCESS_KEY) {
    if (env.R2_ACCESS_KEY_ID || env.R2_SECRET_ACCESS_KEY || env.R2_BUCKET_NAME) {
      console.warn("Incomplete R2 configuration; media storage stays disabled");
    }
    return {};
  }

  const values: Record<string, string> = {};
  for (const key of R2_ENV_KEYS) {
    const value = env[key];
    if (value) {
      values[key] = value;
    }
  }
  return values;
}

const CONTAINER_PORT = 8080;
const CONTAINER_INSTANCE = "standard-1";
const INACTIVITY_TIMEOUT_MS = 5 * 60 * 1000;
const MAX_REQUEST_BYTES = 2 * 1024 * 1024;
const API_POOL_SIZE = 3;

function isApiPath(pathname: string): boolean {
  return pathname === "/health" || pathname.startsWith("/v1/");
}

function corsHeaders(request: Request, env: Env): Headers {
  const headers = new Headers();
  const origin = request.headers.get("origin");
  if (origin && env.CORS_ALLOWED_ORIGIN && origin === env.CORS_ALLOWED_ORIGIN) {
    headers.set("Access-Control-Allow-Origin", origin);
    headers.set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
    headers.set("Access-Control-Allow-Headers", "Authorization, Content-Type, X-Request-Id");
    headers.set("Access-Control-Max-Age", "3600");
    headers.set("Vary", "Origin");
  }
  return headers;
}

function securityHeaders(): Headers {
  const headers = new Headers();
  headers.set("X-Content-Type-Options", "nosniff");
  headers.set("X-Frame-Options", "DENY");
  headers.set("Referrer-Policy", "no-referrer");
  headers.set("Cross-Origin-Resource-Policy", "same-site");
  return headers;
}

async function boundedRequest(request: Request): Promise<Request | Response> {
  if (!["POST", "PUT", "PATCH"].includes(request.method)) {
    return request;
  }

  const contentLength = Number(request.headers.get("content-length") ?? "0");
  if (Number.isFinite(contentLength) && contentLength > MAX_REQUEST_BYTES) {
    return new Response("Request body too large", { status: 413 });
  }

  const body = await request.arrayBuffer();
  if (body.byteLength > MAX_REQUEST_BYTES) {
    return new Response("Request body too large", { status: 413 });
  }

  return new Request(request, { body });
}

export class ApiContainer extends DurableObject<Env> {
  private starting: Promise<void> | undefined;

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    if (ctx.container?.running) {
      void ctx.blockConcurrencyWhile(() =>
        ctx.container!.setInactivityTimeout(INACTIVITY_TIMEOUT_MS),
      );
    }
  }

  async fetch(request: Request): Promise<Response> {
    await this.startAndWaitForPort();

    const url = new URL(request.url);
    url.protocol = "http:";
    url.host = "container";
    const forwarded = new Request(url, request);
    forwarded.headers.delete("host");
    return this.ctx.container!.getTcpPort(CONTAINER_PORT).fetch(forwarded);
  }

  private async startAndWaitForPort(): Promise<void> {
    this.starting ??= this.startContainer().finally(() => {
      this.starting = undefined;
    });
    await this.starting;
  }

  private async startContainer(): Promise<void> {
    const container = this.ctx.container;
    if (!container) {
      throw new Error("Container binding is unavailable");
    }

    if (!this.env.DATABASE_URL || !this.env.SUPABASE_URL) {
      throw new Error("DATABASE_URL and SUPABASE_URL must be configured");
    }

    if (!container.running) {
      container.start({
        image: container.images.base,
        instance: CONTAINER_INSTANCE,
        enableInternet: true,
        env: {
          BIND_ADDR: `0.0.0.0:${CONTAINER_PORT}`,
          RUST_LOG: "websachat_api=info",
          DATABASE_URL: this.env.DATABASE_URL,
          SUPABASE_URL: this.env.SUPABASE_URL,
          SUPABASE_JWT_AUDIENCE: this.env.SUPABASE_JWT_AUDIENCE,
          ...containerR2Env(this.env),
        },
      });
    }

    await container.setInactivityTimeout(INACTIVITY_TIMEOUT_MS);
    const port = container.getTcpPort(CONTAINER_PORT);
    let lastError: unknown;

    for (let attempt = 0; attempt < 100; attempt += 1) {
      try {
        const response = await port.fetch("http://container/health", {
          signal: AbortSignal.timeout(1000),
        });
        await response.body?.cancel();
        if (!response.ok) {
          throw new Error(`Container health check returned ${response.status}`);
        }
        return;
      } catch (error) {
        lastError = error;
        await scheduler.wait(200);
      }
    }

    throw new Error("Container did not become ready", { cause: lastError });
  }
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (!isApiPath(url.pathname)) {
      return new Response("Not found", { status: 404 });
    }

    if (request.method === "OPTIONS") {
      const headers = corsHeaders(request, env);
      return new Response(null, { status: headers.has("Access-Control-Allow-Origin") ? 204 : 403, headers });
    }

    const requestId = request.headers.get("x-request-id") ?? crypto.randomUUID();
    const cors = corsHeaders(request, env);
    const security = securityHeaders();
    const responseHeaders = new Headers(security);
    cors.forEach((value, key) => responseHeaders.set(key, value));
    responseHeaders.set("X-Request-Id", requestId);

    if (url.pathname.startsWith("/v1/")) {
      const rateLimitKey = request.headers.get("cf-connecting-ip") ?? "unknown";
      const { success } = await env.API_RATE_LIMITER.limit({
        key: `${rateLimitKey}:${url.pathname}`,
      });
      if (!success) {
        responseHeaders.set("Retry-After", "60");
        return new Response("Too many requests", { status: 429, headers: responseHeaders });
      }
    }

    const bounded = await boundedRequest(request);
    if (bounded instanceof Response) {
      bounded.headers.forEach((value, key) => responseHeaders.set(key, value));
      return new Response(bounded.body, {
        status: bounded.status,
        headers: responseHeaders,
      });
    }

    const headers = new Headers(bounded.headers);
    headers.set("x-request-id", requestId);
    const forwardedRequest = new Request(bounded, { headers });

    const instanceIndex = url.pathname === "/health" ? 0 : Math.floor(Math.random() * API_POOL_SIZE);
    const instanceName = `api-${instanceIndex}`;

    try {
      const response = await env.API_CONTAINER.getByName(instanceName).fetch(forwardedRequest);
      responseHeaders.forEach((value, key) => response.headers.set(key, value));
      return response;
    } catch (error) {
      console.error("API container request failed", { requestId, error });
      return new Response("Upstream API unavailable", {
        status: 502,
        headers: responseHeaders,
      });
    }
  },
};
