import { next, rewrite } from "@vercel/functions";

const INTERNAL = "66739d8925178b852ddc3035e2f99069";
const STAGE_TOKEN = "d21393bf4fbe9a0685fd049397ae3481";

function notFound() {
  return new Response("Not found", {
    status: 404,
    headers: {
      "Content-Type": "text/plain; charset=utf-8",
      "Cache-Control": "no-store",
      "Referrer-Policy": "no-referrer",
      "X-Content-Type-Options": "nosniff"
    }
  });
}

export default function middleware(request) {
  const url = new URL(request.url);
  const userAgent = (request.headers.get("user-agent") || "").toLowerCase();
  const isRoblox = userAgent.includes("roblox");

  if (url.pathname === "/stage1.lua" || url.pathname === "/main.lua") {
    if (url.searchParams.get("internal") === INTERNAL) {
      return next();
    }

    return notFound();
  }

  if (url.pathname === "/") {
    if (isRoblox) {
      return rewrite(new URL("/stage1.lua?internal=" + INTERNAL, url.origin));
    }

    return next();
  }

  if (url.pathname === "/main") {
    if (request.method !== "GET" && request.method !== "POST") {
      return notFound();
    }

    if (request.headers.get("x-loader-stage") === STAGE_TOKEN) {
      return rewrite(new URL("/main.lua?internal=" + INTERNAL, url.origin));
    }

    return notFound();
  }

  return next();
}

export const config = {
  matcher: ["/", "/main", "/stage1.lua", "/main.lua"]
};
