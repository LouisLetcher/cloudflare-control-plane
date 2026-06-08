export interface Env {
  STATE: KVNamespace;
  WEBHOOK_URL: string;
}

type EmailMessage = {
  from: string;
  to: string;
  subject?: string;
  headers?: Record<string, string>;
};

/** Idempotent email ingress: dedupe by Message-ID in KV, forward metadata to webhook. */
export default {
  async email(message: ForwardableEmailMessage, env: Env, ctx: ExecutionContext): Promise<void> {
    const parsed = await new Response(message.raw).json().catch(() => ({})) as EmailMessage;
    const messageId = parsed.headers?.["Message-ID"] ?? parsed.headers?.["message-id"] ?? `${parsed.from}:${parsed.to}:${parsed.subject}`;
    const dedupeKey = `seen:${messageId}`;

    if (await env.STATE.get(dedupeKey)) {
      return;
    }

    await env.STATE.put(dedupeKey, "1", { expirationTtl: 60 * 60 * 24 * 30 });

    const payload = {
      from: parsed.from,
      to: parsed.to,
      subject: parsed.subject ?? "",
      received_at: new Date().toISOString(),
    };

    if (env.WEBHOOK_URL.startsWith("http")) {
      ctx.waitUntil(
        fetch(env.WEBHOOK_URL, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        }),
      );
    }
  },

  async fetch(request: Request): Promise<Response> {
    if (request.method === "GET" && new URL(request.url).pathname === "/health") {
      return new Response(JSON.stringify({ ok: true }), { headers: { "Content-Type": "application/json" } });
    }
    return new Response("Not found", { status: 404 });
  },
};
