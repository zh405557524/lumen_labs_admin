(function () {
  "use strict";

  var storageKey = "lumen-piano-language";
  var supported = { zh: true, en: true };

  function normalized(value) {
    if (!value) return null;
    var language = value.toLowerCase().split("-")[0];
    return supported[language] ? language : null;
  }

  function queryLanguage() {
    try {
      return normalized(new URLSearchParams(window.location.search).get("lang"));
    } catch (_) {
      return null;
    }
  }

  function savedLanguage() {
    try {
      return normalized(window.localStorage.getItem(storageKey));
    } catch (_) {
      return null;
    }
  }

  function browserLanguage() {
    return normalized(window.navigator.language) || "en";
  }

  function metadata(language) {
    var root = document.documentElement;
    return {
      title: root.getAttribute("data-title-" + language) || document.title,
      description: root.getAttribute("data-description-" + language) || ""
    };
  }

  function localizedUrl(anchor, language) {
    try {
      var url = new URL(anchor.getAttribute("href"), window.location.href);
      if (url.origin === window.location.origin) {
        url.searchParams.set("lang", language);
        return url.pathname + url.search + url.hash;
      }
    } catch (_) {
      return anchor.getAttribute("href");
    }
    return anchor.getAttribute("href");
  }

  function applyLanguage(language, persist) {
    var next = normalized(language) || "en";
    var root = document.documentElement;
    var meta = metadata(next);

    root.setAttribute("data-language", next);
    root.setAttribute("lang", next === "zh" ? "zh-CN" : "en");
    document.title = meta.title;

    var description = document.querySelector('meta[name="description"]');
    if (description) description.setAttribute("content", meta.description);

    document.querySelectorAll("[data-language-toggle]").forEach(function (button) {
      var target = next === "zh" ? "en" : "zh";
      button.textContent = target === "zh" ? "中" : "EN";
      button.setAttribute(
        "aria-label",
        target === "zh" ? "切换至中文" : "Switch to English"
      );
      button.setAttribute("lang", target === "zh" ? "zh-CN" : "en");
    });

    document.querySelectorAll("[data-preserve-language]").forEach(function (anchor) {
      anchor.setAttribute("href", localizedUrl(anchor, next));
    });

    if (persist) {
      try {
        window.localStorage.setItem(storageKey, next);
      } catch (_) {
        // Storage may be disabled; the visible selection still applies.
      }
      try {
        var current = new URL(window.location.href);
        current.searchParams.set("lang", next);
        window.history.replaceState(null, "", current.pathname + current.search + current.hash);
      } catch (_) {
        // URL rewriting is an enhancement only.
      }
    }
  }

  var initial = queryLanguage() || savedLanguage() || browserLanguage();
  applyLanguage(initial, false);

  document.querySelectorAll("[data-language-toggle]").forEach(function (button) {
    button.addEventListener("click", function () {
      var current = document.documentElement.getAttribute("data-language") || "en";
      applyLanguage(current === "zh" ? "en" : "zh", true);
    });
  });
})();
