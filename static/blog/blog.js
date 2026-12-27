(function() {
  // Copy buttons for code blocks, removed where the clipboard API is missing
  // (pages not served over HTTPS)
  document.querySelectorAll('.copy-btn').forEach((btn) => {
    if (!navigator.clipboard) {
      btn.remove();
      return;
    }
    let timer;
    const show = (label) => {
      btn.textContent = label;
      clearTimeout(timer);
      timer = setTimeout(() => { btn.textContent = 'copy'; }, 1500);
    };
    btn.addEventListener('click', () => {
      const pre = btn.closest('.pre-wrapper').querySelector('pre');
      navigator.clipboard.writeText(pre.textContent)
        .then(() => show('copied!'), () => show('copy failed'));
    });
  });

  // Coming from a filtered list, the back links return to it rather than to
  // every post
  if (document.referrer) {
    const from = new URL(document.referrer);
    if (from.origin === location.origin && from.pathname === '/') {
      document.querySelectorAll('.site-nav a, a.back').forEach((link) => {
        link.search = from.search;
      });
    }
  }

  // Demo videos autoplay like a GIF, unless the reader asked for less motion
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) {
    document.querySelectorAll('video[autoplay]').forEach((video) => {
      video.autoplay = false;
      video.pause();
    });
  }

  // TOC highlighting
  const toc = document.querySelector('.toc');
  const article = document.querySelector('article');
  if (!toc || !article) return;

  const links = [...toc.querySelectorAll('a[href^="#"]')]
    .map((el) => ({ el, target: document.getElementById(el.hash.slice(1)) }))
    .filter((link) => link.target);
  if (links.length < 2) return;

  let hovered = null;
  let ticking = false;

  const highlight = (current) => {
    links.forEach((link) => link.el.classList.toggle('active', link === current));
  };

  const highlightByScroll = () => {
    if (hovered) return;
    const y = scrollY + 100;
    let current = links[0];
    for (const link of links) {
      if (link.target.offsetTop <= y) current = link;
    }
    highlight(current);
  };

  window.addEventListener('scroll', () => {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(() => { highlightByScroll(); ticking = false; });
  });

  article.addEventListener('mouseover', (e) => {
    const section = e.target.closest('section[id]');
    if (!section) return;
    hovered = links.find((link) => link.target.id === section.id);
    if (hovered) highlight(hovered);
  });

  article.addEventListener('mouseleave', () => {
    hovered = null;
    highlightByScroll();
  });

  highlightByScroll();
})();
