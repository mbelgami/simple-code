const express = require("express");
const { Pool } = require("pg");
const client = require("prom-client");

const port = Number(process.env.PORT || 3000);

const pool = new Pool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT || 5432),
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  max: 10,
});

const register = new client.Registry();
register.setDefaultLabels({ app: "my-app-backend" });
client.collectDefaultMetrics({ register });

const httpDuration = new client.Histogram({
  name: "http_request_duration_seconds",
  help: "HTTP request duration in seconds",
  labelNames: ["method", "route", "status"],
  registers: [register],
});

const app = express();
app.disable("x-powered-by");
app.use(express.json({ limit: "100kb" }));

app.use((req, res, next) => {
  const end = httpDuration.startTimer();
  res.on("finish", () => end({ method: req.method, route: req.route ? req.route.path : "unmatched", status: res.statusCode }));
  next();
});

app.get("/api/health", (req, res) => res.json({ status: "ok", env: process.env.APP_ENV }));

app.get("/api/ready", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({ status: "ready" });
  } catch {
    res.status(503).json({ status: "db-unavailable" });
  }
});

app.get("/api/items", async (req, res, next) => {
  try {
    const { rows } = await pool.query("SELECT id, name, created_at FROM items ORDER BY id DESC LIMIT 50");
    res.json(rows);
  } catch (err) {
    next(err);
  }
});

app.post("/api/items", async (req, res, next) => {
  const name = typeof req.body?.name === "string" ? req.body.name.trim() : "";
  if (!name || name.length > 100) return res.status(400).json({ error: "name must be 1-100 characters" });
  try {
    const { rows } = await pool.query("INSERT INTO items (name) VALUES ($1) RETURNING id, name, created_at", [name]);
    res.status(201).json(rows[0]);
  } catch (err) {
    next(err);
  }
});

app.get("/metrics", async (req, res) => {
  res.set("Content-Type", register.contentType);
  res.end(await register.metrics());
});

app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ error: "internal error" });
});

async function migrate(attempt = 1) {
  try {
    await pool.query(
      "CREATE TABLE IF NOT EXISTS items (id SERIAL PRIMARY KEY, name TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now())"
    );
    console.log("migration complete");
  } catch (err) {
    console.warn(`migration attempt ${attempt} failed: ${err.message}`);
    setTimeout(() => migrate(attempt + 1), Math.min(attempt * 2000, 15000));
  }
}

const server = app.listen(port, () => {
  console.log(`backend listening on :${port} (env=${process.env.APP_ENV})`);
  migrate();
});

process.on("SIGTERM", () => {
  server.close(() => pool.end().finally(() => process.exit(0)));
});
