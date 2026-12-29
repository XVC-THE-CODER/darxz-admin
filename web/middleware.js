import { next, rewrite } from "@vercel/functions";

const INTERNAL = "a4afea6908a570c57bcdeb6a6e95e1b0";

export default function middleware(request) {
  const url = new URL(request.url);
  const userAgent = (request.headers.get("user-agent") || "").toLowerCase();

  if (url.pathname === "/main.lua") {
    if (url.searchParams.get("internal") === INTERNAL) {
      return next();
    }

    return new Response("Not found", {
      status: 404,
      headers: {
        "Content-Type": "text/plain; charset=utf-8",
        "Cache-Control": "no-store"
      }
    });
  }

  if (userAgent.includes("roblox")) {
    return rewrite(new URL("/main.lua?internal=" + INTERNAL, url.origin));
  }

  return next();
}

export const config = {
  matcher: ["/", "/main.lua"]
};
