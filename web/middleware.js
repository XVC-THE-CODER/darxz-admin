import { next, rewrite } from "@vercel/functions";

const INTERNAL = "1358a31a9ec55fb9bb313b5d0f75b06f";
const STAGE_TOKEN = "050fff3b8deadcf1ce2709317ae7ece4";

const BLOCKED_AGENTS = [
  "bot",
  "crawler",
  "spider",
  "curl",
  "wget",
  "python-requests",
  "python-urllib",
  "axios",
  "node-fetch",
  "go-http-client",
  "java/",
  "libwww-perl",
  "scrapy",
  "headless",
  "phantomjs",
  "selenium",
  "puppeteer",
  "playwright",
  "ahrefs",
  "semrush",
  "mj12",
  "dotbot",
  "petalbot",
  "bytespider",
  "gptbot",
  "claudebot",
  "ccbot",
  "facebookexternalhit",
  "postmanruntime",
  "insomnia",
  "httpclient",
  "okhttp",
  "reqwest",
  "aiohttp",
  "httpx",
  "uptime",
  "pingdom",
  "monitor"
];

function notFound() {
  return new Response("Not found", {
    status: 404,
    headers: {
      "Content-Type": "text/plain; charset=utf-8",
      "Cache-Control": "no-store",
      "X-Robots-Tag": "noindex, nofollow",
      "Referrer-Policy": "no-referrer",
      "X-Content-Type-Options": "nosniff"
    }
  });
}

function isBlockedAgent(userAgent) {
  if (!userAgent) {
    return true;
  }

  return BLOCKED_AGENTS.some((name) => userAgent.includes(name));
}

function hasValidClientProof(request) {
  const placeId = request.headers.get("x-client-place") || "";
  const userId = request.headers.get("x-client-user") || "";
  const jobId = request.headers.get("x-client-job") || "";
  const stageTime = Number(request.headers.get("x-stage-time") || "0");
  const nonce = request.headers.get("x-stage-nonce") || "";
  const now = Math.floor(Date.now() / 1000);

  if (!/^[1-9]\d*$/.test(placeId)) {
    return false;
  }

  if (!/^[1-9]\d*$/.test(userId)) {
    return false;
  }

  if (!/^[A-Za-z0-9-]{8,}$/.test(jobId)) {
    return false;
  }

  if (!Number.isFinite(stageTime) || Math.abs(now - stageTime) > 180) {
    return false;
  }

  if (!/^[A-Za-z0-9]{12,}$/.test(nonce)) {
    return false;
  }

  return true;
}

export default function middleware(request) {
  const url = new URL(request.url);
  const userAgent = (request.headers.get("user-agent") || "").toLowerCase();
  const accept = (request.headers.get("accept") || "").toLowerCase();
  const isRoblox = userAgent.includes("roblox");

  if (url.pathname === "/stage1.lua" || url.pathname === "/main.lua") {
    if (url.searchParams.get("internal") === INTERNAL) {
      return next();
    }

    return notFound();
  }

  if (isBlockedAgent(userAgent)) {
    return notFound();
  }

  if (url.pathname === "/") {
    if (isRoblox) {
      return rewrite(new URL("/stage1.lua?internal=" + INTERNAL, url.origin));
    }

    if (userAgent.includes("mozilla") && accept.includes("text/html")) {
      return next();
    }

    return notFound();
  }

  if (url.pathname === "/main") {
    if (request.method !== "GET" && request.method !== "POST") {
      return notFound();
    }

    if (request.headers.get("x-loader-stage") !== STAGE_TOKEN) {
      return notFound();
    }

    if (!hasValidClientProof(request)) {
      return notFound();
    }

    return rewrite(new URL("/main.lua?internal=" + INTERNAL, url.origin));
  }

  return next();
}

export const config = {
  matcher: ["/", "/main", "/stage1.lua", "/main.lua"]
};
