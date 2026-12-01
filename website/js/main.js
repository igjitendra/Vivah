(function () {
  var root = document.documentElement;
  var savedTheme = localStorage.getItem('vya_site_theme');
  if (savedTheme === 'light' || savedTheme === 'dark') {
    root.setAttribute('data-theme', savedTheme);
  } else if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
    root.setAttribute('data-theme', 'dark');
  } else {
    root.setAttribute('data-theme', 'light');
  }

  var savedLang = localStorage.getItem('vya_site_lang');
  if (savedLang === 'en' || savedLang === 'hi') {
    root.setAttribute('data-lang', savedLang);
  } else {
    root.setAttribute('data-lang', 'hi');
  }

  document.addEventListener('DOMContentLoaded', function () {
    // Theme toggle
    var themeBtn = document.getElementById('themeToggle');
    function syncThemeBtn() {
      if (!themeBtn) return;
      var isDark = root.getAttribute('data-theme') === 'dark';
      themeBtn.setAttribute('aria-label', isDark ? 'Switch to light theme' : 'Switch to dark theme');
      themeBtn.textContent = isDark ? 'Light' : 'Dark';
    }
    syncThemeBtn();
    if (themeBtn) {
      themeBtn.addEventListener('click', function () {
        var next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
        root.setAttribute('data-theme', next);
        localStorage.setItem('vya_site_theme', next);
        syncThemeBtn();
      });
    }

    // Language toggle (Hindi <-> English)
    var langBtn = document.getElementById('langToggle');
    function syncLangBtn() {
      if (!langBtn) return;
      var current = root.getAttribute('data-lang') || 'hi';
      langBtn.textContent = current === 'hi' ? 'EN' : 'हिन्दी';
    }
    syncLangBtn();
    if (langBtn) {
      langBtn.addEventListener('click', function () {
        var current = root.getAttribute('data-lang') || 'hi';
        var next = current === 'hi' ? 'en' : 'hi';
        root.setAttribute('data-lang', next);
        localStorage.setItem('vya_site_lang', next);
        syncLangBtn();
      });
    }

    // Mobile drawer toggle
    var menuBtn = document.getElementById('menuToggle');
    var navLinks = document.getElementById('navLinks');
    if (menuBtn && navLinks) {
      menuBtn.addEventListener('click', function () {
        navLinks.classList.toggle('open');
      });
    }

    // Copy SHA-256 checksum
    var copyBtn = document.getElementById('copyHashBtn');
    var hashCode = document.getElementById('apkHashCode');
    if (copyBtn && hashCode) {
      copyBtn.addEventListener('click', function () {
        var text = hashCode.textContent.trim();
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(function () {
            copyBtn.textContent = root.getAttribute('data-lang') === 'en' ? 'Copied' : 'कॉपी हुआ';
            setTimeout(function () {
              copyBtn.textContent = root.getAttribute('data-lang') === 'en' ? 'Copy' : 'कॉपी';
            }, 1800);
          });
        }
      });
    }

    // Screenshot Lightbox
    var modal = document.getElementById('screenModal');
    var modalTitle = document.getElementById('modalTitle');
    var modalBody = document.getElementById('modalBody');
    var modalClose = document.getElementById('modalClose');
    if (modal && modalTitle && modalBody) {
      document.querySelectorAll('[data-screen-title]').forEach(function (tile) {
        tile.addEventListener('click', function () {
          var isEn = root.getAttribute('data-lang') === 'en';
          modalTitle.textContent = isEn
            ? (tile.getAttribute('data-screen-title-en') || tile.getAttribute('data-screen-title'))
            : tile.getAttribute('data-screen-title');
          modalBody.textContent = isEn
            ? (tile.getAttribute('data-screen-desc-en') || tile.getAttribute('data-screen-desc'))
            : tile.getAttribute('data-screen-desc');
          modal.classList.add('open');
        });
      });
      if (modalClose) {
        modalClose.addEventListener('click', function () {
          modal.classList.remove('open');
        });
      }
      modal.addEventListener('click', function (e) {
        if (e.target === modal) modal.classList.remove('open');
      });
      document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') modal.classList.remove('open');
      });
    }

    // Search & Category filter for Tutorials / Articles hub
    var filterInput = document.getElementById('hubSearch');
    var filterCards = document.querySelectorAll('[data-category]');
    var chipBtns = document.querySelectorAll('[data-filter]');
    if (filterCards.length > 0) {
      var activeCat = 'all';
      function applyHubFilter() {
        var q = filterInput ? filterInput.value.trim().toLowerCase() : '';
        filterCards.forEach(function (card) {
          var cat = card.getAttribute('data-category') || '';
          var text = card.textContent.toLowerCase();
          var catOk = activeCat === 'all' || cat === activeCat;
          var qOk = !q || text.indexOf(q) !== -1;
          card.style.display = catOk && qOk ? '' : 'none';
        });
      }
      chipBtns.forEach(function (btn) {
        btn.addEventListener('click', function () {
          chipBtns.forEach(function (b) { b.classList.remove('active'); });
          btn.classList.add('active');
          activeCat = btn.getAttribute('data-filter') || 'all';
          applyHubFilter();
        });
      });
      if (filterInput) {
        filterInput.addEventListener('input', applyHubFilter);
      }
    }

    // Dynamic GitHub Releases APK Link Enhancement
    var dlBtns = document.querySelectorAll('.dynamic-apk-dl');
    var verBadges = document.querySelectorAll('.latest-version-badge');
    if (dlBtns.length > 0 && window.fetch) {
      fetch('https://api.github.com/repos/igjitendra/Vivah/releases/latest', {
        headers: { 'Accept': 'application/vnd.github+json' }
      })
        .then(function (r) { return r.ok ? r.json() : null; })
        .then(function (data) {
          if (!data || !Array.isArray(data.assets)) return;
          var apk = data.assets.find(function (a) {
            return a.name && a.name.toLowerCase().endsWith('.apk');
          });
          if (apk && apk.browser_download_url) {
            dlBtns.forEach(function (btn) { btn.href = apk.browser_download_url; });
          }
          if (data.tag_name) {
            verBadges.forEach(function (el) { el.textContent = data.tag_name; });
          }
        })
        .catch(function () {});
    }

    // Contact inquiry mailto form
    var contactForm = document.getElementById('contactForm');
    if (contactForm) {
      contactForm.addEventListener('submit', function (e) {
        e.preventDefault();
        var name = (document.getElementById('cName') || {}).value || '';
        var subject = (document.getElementById('cSubject') || {}).value || 'Vyavahaar Support';
        var msg = (document.getElementById('cMsg') || {}).value || '';
        var body = encodeURIComponent('Name: ' + name + '\n\n' + msg);
        window.location.href = 'mailto:jitendraeditiz@gmail.com?subject=' + encodeURIComponent(subject) + '&body=' + body;
      });
    }
  });
})();
