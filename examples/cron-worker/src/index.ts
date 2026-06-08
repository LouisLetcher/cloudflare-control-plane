export interface Env {
  APP_STATE: KVNamespace;
  ADMIN_SECRET: string;
}

async function constantTimeEqual(a: string, b: string): Promise<boolean> {
  const enc = new TextEncoder();
  const left = enc.encode(a);
  const right = enc.encode(b);
  if (left.length !== right.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < left.length; i++) {
    diff |= left[i] ^ right[i];
  }
  return diff === 0;
}

function unauthorized(): Response {
  return new Response(JSON.stringify({ ok: false, error: "unauthorized" }), {
    status: 401,
    headers: { "Content-Type": "application/json" },
  });
}

/** Reference cron worker: KV heartbeat + bearer-protected /admin. */
export default {
  async scheduled(_controller: ScheduledController, env: Env, ctx: ExecutionContext): Promise<void> {
    const key = "last_run";
    const now = new Date().toISOString();
    ctx.waitUntil(env.APP_STATE.put(key, now));
  },

  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/health") {
      const lastRun = await env.APP_STATE.get("last_run");
      return Response.json({ ok: true, last_run: lastRun });
    }

    if (url.pathname === "/admin") {
      const auth = request.headers.get("Authorization") ?? "";
      const token = auth.startsWith("Bearer ") ? auth.slice(7) : "";
      if (!token || !(await constantTimeEqual(token, env.ADMIN_SECRET))) {
        return unauthorized();
      }
      if (request.method === "POST") {
        await env.APP_STATE.put("manual_trigger", new Date().toISOString());
        return Response.json({ ok: true, triggered: true });
      }
      return Response.json({ ok: true, admin: true });
    }

    return new Response("Not found", { status: 404 });
  },
};
