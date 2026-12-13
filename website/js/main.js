/* Vyavahaar · Static Site Runtime (Streak-parity) */
(function () {
  var root = document.documentElement;
  var calm = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  function store(key, value) {
    try {
      if (value === undefined) return localStorage.getItem(key);
      localStorage.setItem(key, String(value));
    } catch (e) {
      return null;
    }
    return value;
  }

  /* Language Switcher (hi / en) */
  var langBtn = document.getElementById('lang');
  if (langBtn) {
    langBtn.addEventListener('click', function () {
      var next = root.dataset.lang === 'hi' ? 'en' : 'hi';
      store('vyavahaar-lang', next);
      root.dataset.lang = next;
      root.lang = next;
      langBtn.setAttribute('aria-pressed', next === 'hi' ? 'true' : 'false');
    });
  }

  /* Sticky Top Bar Border State & Responsive Mobile Menu */
  var bar = document.querySelector('.bar');
  if (bar) {
    var onScroll = function () {
      bar.classList.toggle('is-down', window.scrollY > 8);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    var barEnd = bar.querySelector('.bar__end');
    var nav = bar.querySelector('.nav');
    if (barEnd && nav) {
      var menuBtn = document.createElement('button');
      menuBtn.type = 'button';
      menuBtn.className = 'nav-toggle';
      menuBtn.setAttribute('aria-label', 'Toggle navigation');
      menuBtn.setAttribute('aria-expanded', 'false');
      menuBtn.innerHTML = '<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg>';
      barEnd.appendChild(menuBtn);

      var setMenuOpen = function (open) {
        bar.classList.toggle('is-open', open);
        menuBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
      };

      menuBtn.addEventListener('click', function (ev) {
        ev.stopPropagation();
        setMenuOpen(!bar.classList.contains('is-open'));
      });

      nav.querySelectorAll('a').forEach(function (link) {
        link.addEventListener('click', function () { setMenuOpen(false); });
      });

      document.addEventListener('click', function (ev) {
        if (!bar.contains(ev.target)) setMenuOpen(false);
      });
    }
  }

  /* Animated Shimmer Grid behind Hero Phones (#heat) */
  var heat = document.getElementById('heat');
  if (heat) {
    var cells = [];
    for (var i = 0; i < 30 * 22; i += 1) {
      var cell = document.createElement('i');
      heat.appendChild(cell);
      cells.push(cell);
    }
    var paint = function (c) {
      var on = Math.random() > 0.44;
      var level = 0.20 + Math.random() * 0.48;
      c.style.background = on
        ? 'rgba(224,116,66,' + level.toFixed(2) + ')'
        : 'rgba(255,255,255,.045)';
      c.style.boxShadow = on && level > 0.56 ? '0 0 10px rgba(224,116,66,.42)' : 'none';
    };
    cells.forEach(paint);
    if (!calm) {
      window.setInterval(function () {
        for (var j = 0; j < 4; j += 1) {
          paint(cells[Math.floor(Math.random() * cells.length)]);
        }
      }, 720);
    }
  }

  /* Horizontal Shelf Carousel Controls */
  var shelf = document.getElementById('shelf');
  if (shelf) {
    var nudges = document.querySelectorAll('[data-shelf]');
    var backBtn = nudges[0];
    var nextBtn = nudges[1];
    var step = function () {
      var shot = shelf.querySelector('.shot');
      return (shot ? shot.offsetWidth : 260) + 26;
    };
    var syncNudge = function () {
      if (!backBtn || !nextBtn) return;
      backBtn.disabled = shelf.scrollLeft < 8;
      nextBtn.disabled = shelf.scrollLeft + shelf.clientWidth > shelf.scrollWidth - 8;
    };
    nudges.forEach(function (btn) {
      btn.addEventListener('click', function () {
        shelf.scrollBy({ left: Number(btn.dataset.shelf) * step() * 2, behavior: calm ? 'auto' : 'smooth' });
      });
    });
    shelf.addEventListener('scroll', syncNudge, { passive: true });
    window.addEventListener('resize', syncNudge);
    syncNudge();
  }

  /* Lightbox Dialog (.lb) */
  var lb = document.getElementById('lb');
  if (lb) {
    var lbStage = lb.querySelector('.lb__stage');
    var lbCap = lb.querySelector('.lb__cap');
    var lbList = [];
    var lbAt = 0;

    var captionOf = function (el) {
      var item = el.closest('.item-card, .shot');
      if (!item) return '';
      var label = item.querySelector('figcaption, h3');
      if (!label) return '';
      var spans = Array.prototype.slice.call(label.querySelectorAll('.en, .hi'));
      var shown = spans.find(function (s) { return s.offsetParent !== null; });
      return (shown || label).textContent.trim();
    };

    var showAt = function (index) {
      lbAt = (index + lbList.length) % lbList.length;
      var el = lbList[lbAt];
      lbStage.innerHTML = '';
      var img = document.createElement('img');
      var thumb = el.querySelector('img');
      img.src = el.dataset.src || (thumb ? (thumb.currentSrc || thumb.src) : '');
      img.alt = thumb ? thumb.alt : '';
      if (!el.dataset.src) img.className = 'is-phone';
      lbStage.appendChild(img);
      if (lbCap) lbCap.textContent = captionOf(el);
      lb.querySelectorAll('.lb__nav').forEach(function (nav) {
        nav.hidden = lbList.length < 2;
      });
    };

    document.querySelectorAll('.zoom').forEach(function (el) {
      el.addEventListener('click', function () {
        var group = el.dataset.group || 'screens';
        lbList = Array.prototype.slice.call(
          document.querySelectorAll('.zoom[data-group="' + group + '"]')
        ).filter(function (other) { return !other.closest('[hidden]'); });
        if (typeof lb.showModal === 'function') lb.showModal();
        else lb.setAttribute('open', '');
        showAt(Math.max(0, lbList.indexOf(el)));
      });
    });

    lb.addEventListener('click', function (ev) {
      var action = ev.target.closest('[data-lb]');
      if (action) {
        if (action.dataset.lb === 'close') lb.close();
        else showAt(lbAt + Number(action.dataset.lb));
        return;
      }
      if (ev.target === lb || ev.target === lbStage) lb.close();
    });

    lb.addEventListener('close', function () { lbStage.innerHTML = ''; });

    window.addEventListener('keydown', function (ev) {
      if (!lb.open) return;
      if (ev.key === 'ArrowRight') showAt(lbAt + 1);
      if (ev.key === 'ArrowLeft') showAt(lbAt - 1);
    });
  }

  /* Filter Pills (.filters) for Tutorials / Articles */
  var filterBtns = document.querySelectorAll('.filters button[data-filter]');
  if (filterBtns.length) {
    filterBtns.forEach(function (btn) {
      btn.addEventListener('click', function () {
        filterBtns.forEach(function (b) { b.classList.toggle('is-on', b === btn); });
        var kind = btn.dataset.filter;
        document.querySelectorAll('[data-kind]').forEach(function (card) {
          card.hidden = kind !== 'all' && card.dataset.kind !== kind;
        });
      });
    });
  }

  /* Share / Tell a Friend Button ([data-share]) */
  document.querySelectorAll('[data-share]').forEach(function (btn) {
    btn.addEventListener('click', async function () {
      var url = btn.dataset.share;
      if (navigator.share) {
        try {
          await navigator.share({ title: 'Vyavahaar · Offline Family Ledger', url: url });
          return;
        } catch (err) {
          if (err && err.name === 'AbortError') return;
        }
      }
      try {
        await navigator.clipboard.writeText(url);
      } catch (e) {
        return;
      }
      btn.classList.add('is-copied');
      window.setTimeout(function () { btn.classList.remove('is-copied'); }, 2600);
    });
  });

  /* Copy Checksum / Copy Value Buttons ([data-copy]) */
  document.querySelectorAll('[data-copy]').forEach(function (btn) {
    btn.addEventListener('click', async function () {
      var text = btn.dataset.copy;
      if (!text) return;
      try {
        await navigator.clipboard.writeText(text);
        btn.classList.add('is-copied');
        var lbl = btn.querySelector('.copy-label');
        if (lbl) {
          var prev = lbl.textContent;
          lbl.textContent = root.dataset.lang === 'hi' ? 'कॉपी हो गया' : 'SHA-256 Copied';
          window.setTimeout(function () {
            btn.classList.remove('is-copied');
            lbl.textContent = prev;
          }, 2200);
        } else {
          window.setTimeout(function () { btn.classList.remove('is-copied'); }, 2200);
        }
      } catch (e) {}
    });
  });

  /* Live GitHub Repo Metrics (Graceful Enhancement for igjitendra/Vivah) */
  function updateCount(selector, value) {
    if (typeof value !== 'number') return;
    document.querySelectorAll(selector).forEach(function (el) {
      el.textContent = value.toLocaleString();
    });
  }

  var hasStars = document.querySelector('[data-count="stars"]');
  if (hasStars) {
    var cachedStars = Number(store('vyavahaar-stars'));
    if (cachedStars >= 0 && store('vyavahaar-stars') !== null) {
      updateCount('[data-count="stars"]', cachedStars);
    }
    fetch('https://api.github.com/repos/igjitendra/Vivah')
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(function (repo) {
        if (repo && typeof repo.stargazers_count === 'number') {
          store('vyavahaar-stars', repo.stargazers_count);
          updateCount('[data-count="stars"]', repo.stargazers_count);
        }
      })
      .catch(function () {});
  }
})();
