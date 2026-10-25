const $ = (id) => document.getElementById(id);

async function refresh() {
  const health = await fetch("/api/health").then((r) => r.json()).catch(() => null);
  $("health").textContent = health ? `${health.status} (${health.env})` : "unreachable";

  const items = await fetch("/api/items").then((r) => (r.ok ? r.json() : [])).catch(() => []);
  $("items").replaceChildren(...items.map((i) => Object.assign(document.createElement("li"), { textContent: i.name })));
}

$("form").addEventListener("submit", async (e) => {
  e.preventDefault();
  await fetch("/api/items", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ name: $("name").value }),
  });
  $("name").value = "";
  refresh();
});

refresh();
