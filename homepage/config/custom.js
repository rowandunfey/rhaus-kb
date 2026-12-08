// RHaus Homepage custom script (loaded on every page from /api/config/custom.js).
//
// Hides the "Needs attention" tile in the Status row when there is nothing to report,
// and shows it again as soon as something needs attention.
// Signal: attention_count in /status/summary.json (written by status.py, served by Caddy).
// Fallback when that fetch fails: the tile's own text ("All clear" = nothing to report).
// The Status row stays at 3 columns: with the tile hidden, Backups, Storage pool and Offsite backup fill one row.
(function () {
  "use strict";
  var TILE = "Needs attention";
  var ALL_CLEAR = "All clear";
  var SUMMARY_URL = "/status/summary.json";
  var REFRESH_MS = 300000; // same as the tile's refreshInterval
  var count = null; // attention_count from the last good fetch, null if unknown

  function apply() {
    var li = document.querySelector('li.service[data-name="' + TILE + '"]');
    if (!li) return;
    var hide;
    if (count !== null) {
      hide = count === 0;
    } else {
      var text = (li.querySelector(".service-container") || li).textContent || "";
      hide = text.indexOf(ALL_CLEAR) !== -1;
    }
    var want = hide ? "none" : "";
    if (li.style.display !== want) li.style.display = want;
  }

  function refresh() {
    fetch(SUMMARY_URL, { cache: "no-store" })
      .then(function (r) { return r.ok ? r.json() : Promise.reject(r.status); })
      .then(function (j) { count = typeof j.attention_count === "number" ? j.attention_count : null; })
      .catch(function () { count = null; })
      .then(apply);
  }

  // React re-renders the tiles (tab switches, widget refreshes), so re-check on any DOM change.
  var queued = false;
  new MutationObserver(function () {
    if (queued) return;
    queued = true;
    requestAnimationFrame(function () { queued = false; apply(); });
  }).observe(document.documentElement, { childList: true, subtree: true, characterData: true });

  refresh();
  setInterval(refresh, REFRESH_MS);
})();
