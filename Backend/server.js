import express from "express";

const app = express();
const PORT = 3000;

const BACKEND_INFO = {
  name: "TrendBites Backend",
  version: "0.1.0",
  build: "1",
};

// ------------------
// Simple in-memory cache
// ------------------
const cache = new Map();
const CACHE_TTL_MS = 5 * 60 * 1000; // 5 minutes

function getCache(key) {
  const entry = cache.get(key);
  if (!entry) return null;
  if (Date.now() > entry.expires) {
    cache.delete(key);
    return null;
  }
  return entry.data;
}

function setCache(key, data) {
  cache.set(key, {
    data,
    expires: Date.now() + CACHE_TTL_MS
  });
}

// ------------------
// Helpers
// ------------------
function basicSummary(title) {
  return "Trending discussion. Tap to read more.";
}

async function fetchJson(url, headers = {}) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 5000);

  try {
    const res = await fetch(url, {
      headers,
      signal: controller.signal
    });

    if (!res.ok) {
      throw new Error(`Fetch failed ${res.status} for ${url}`);
    }

    return res.json();
  } finally {
    clearTimeout(timeout);
  }
}


// ------------------
// Sources
// ------------------
async function fetchHackerNews() {
  try {
    const ids = await fetchJson(
      "https://hacker-news.firebaseio.com/v0/topstories.json"
    );

    const topIds = ids.slice(0, 10);

    return await Promise.all(
      topIds.map(async (id) => {
        const post = await fetchJson(
          `https://hacker-news.firebaseio.com/v0/item/${id}.json`
        );

        return {
          title: post.title ?? "Untitled",
          summary: basicSummary(post.title),
          source: "Hacker News",
          url: post.url ?? `https://news.ycombinator.com/item?id=${id}`
        };
      })
    );
  } catch (err) {
    console.warn("HN fetch failed:", err.message);
    return [];
  }
}


function categoryToSubreddits(category) {
  switch (category) {
    case "gaming":
      return ["gaming", "Games"];
    case "politics":
      return ["worldnews"];
    case "fashion":
      return ["streetwear", "malefashionadvice"];
    case "crypto":
      return ["CryptoCurrency", "Bitcoin"];
    case "music":
      return ["Music", "hiphopheads"];
    case "movies":
      return ["movies", "boxoffice"];
    default:
      return ["all"];
  }
}

async function fetchReddit(category) {
  const subs = categoryToSubreddits(category);
  const results = [];

  for (const sub of subs) {
    let json;

    try {
      // Try normal Reddit first
      json = await fetchJson(
        `https://www.reddit.com/r/${sub}/hot.json?limit=5&raw_json=1`,
        {
          "User-Agent":
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 " +
            "(KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36",
          "Accept": "application/json,text/html,*/*",
          "Accept-Language": "en-US,en;q=0.9",
          "Referer": "https://www.reddit.com/"
        }
      );
    } catch (err) {
      // Fallback to old.reddit.com
      try {
        json = await fetchJson(
          `https://old.reddit.com/r/${sub}/hot.json?limit=5&raw_json=1`,
          {
            "User-Agent":
              "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 " +
              "(KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36",
            "Accept": "application/json,text/html,*/*",
            "Accept-Language": "en-US,en;q=0.9",
            "Referer": "https://www.reddit.com/"
          }
        );
      } catch (err2) {
        console.warn(`Reddit failed for r/${sub}`);
        continue; // move to next subreddit
      }
    }

    // ✅ PROCESS THE DATA (this was missing)
    const posts = json?.data?.children ?? [];

    for (const p of posts) {
      const d = p.data;
      results.push({
        title: d.title,
        summary: basicSummary(d.title),
        source: `Reddit r/${sub}`,
        url:
          d.url_overridden_by_dest ??
          `https://www.reddit.com${d.permalink}`
      });
    }

    // ✅ Delay per subreddit
    await new Promise(r => setTimeout(r, 400));
  }

  // Deduplicate
  const seen = new Set();
  return results.filter(item => {
    const key = item.title + item.url;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  }).slice(0, 10);
}

//LOGS
app.use((req, _, next) => {
  console.log(`${req.method} ${req.url}`);
  next();
});

// ------------------
// API
// ------------------
app.get("/version", (_, res) => {
  res.json({ name : BACKEND_INFO.name,
             version: BACKEND_INFO.version,
             build: BACKEND_INFO.build
          });
});

app.get("/health", (_, res) => {
  res.json({ ok: true });
});

app.get("/trends", async (req, res) => {
  const category = String(req.query.category || "tech").toLowerCase();

  const cacheKey = `trends:${category}`;
  const cached = getCache(cacheKey);
  if (cached) {
    return res.json(cached);
  }

  try {
    let items;

    if (category === "tech") {
      items = await fetchHackerNews();
    } else {
      items = await fetchReddit(category);
    }

    const response = {
      category,
      items
    };

    if (items.length > 0) {
      setCache(cacheKey, response);
    }
    res.json(response);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Failed to fetch trends" });
  }
});

// ------------------
// Start server
// ------------------

app.listen(PORT, "0.0.0.0", () => {
  console.log(`TrendBites MVP backend backend running on http://localhost:${PORT}`);
});