document.addEventListener("DOMContentLoaded", () => {
  const filter = document.querySelector(".tags-filter");
  if (!filter) return;
  const buttons = new Map(
    [...filter.querySelectorAll(".tag-btn")].map((btn) => [btn.dataset.tag, btn]),
  );
  const items = [...document.querySelectorAll("ul li[data-tags]")]
    .map((li) => ({
      el: li,
      tags: new Set(li.dataset.tags.split(",")),
    }));
  const active = new Set();

  const update = () => {
    for (const [tag, btn] of buttons) {
      btn.setAttribute("aria-pressed", String(active.has(tag)));
    }
    for (const { el, tags } of items) {
      const match = active.size === 0 || [...active].some((t) => tags.has(t));
      el.style.display = match ? "" : "none";
    }
  };

  // The selection lives in ?tags=a,b, so a filtered list can be linked to
  const saveToUrl = () => {
    const url = new URL(location.href);
    url.search = active.size
      ? `?tags=${[...active].map(encodeURIComponent).join(",")}`
      : "";
    history.replaceState(null, "", url);
  };

  const fromUrl = new URLSearchParams(location.search).get("tags") ?? "";
  for (const tag of fromUrl.split(",")) {
    if (buttons.has(tag)) active.add(tag);
  }

  filter.addEventListener("click", (e) => {
    const btn = e.target.closest(".tag-btn");
    if (!btn) return;
    const tag = btn.dataset.tag;
    if (active.has(tag)) {
      active.delete(tag);
    } else {
      active.add(tag);
    }
    update();
    saveToUrl();
  });

  update();
});
