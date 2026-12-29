import { next, rewrite } from "@vercel/functions";

export default function middleware(request) {
  const url = new URL(request.url);
  const userAgent = (request.headers.get("user-agent") || "").toLowerCase();
  const accept = (request.headers.get("accept") || "").toLowerCase();

  if (url.searchParams.get("html") === "1") {
    return next();
  }

  const isBrowser = userAgent.includes("mozilla") && accept.includes("text/html");
  const isRoblox = userAgent.includes("roblox");

  if (url.searchParams.get("raw") === "1" || isRoblox || !isBrowser) {
    return rewrite(new URL("/main.lua", url.origin));
  }

  return next();
}

export const config = {
  matcher: "/"
};
