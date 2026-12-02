// RHaus KB: tables with headings get sortable columns; tables with 6+ rows also get a filter box.
// Click a column heading to sort (again to reverse). Type in the box to show only matching rows.
(function () {
  function cellValue(td) {
    var t = (td ? td.textContent : "").trim();
    var ip = t.match(/^(?:192\.168\.4)?\.(\d{1,3})\b/) || t.match(/^192\.168\.\d+\.(\d+)/);
    if (ip) return { n: parseInt(ip[1], 10), s: t.toLowerCase() };
    var d = t.match(/^(\d{4})-(\d{2})-(\d{2})/);
    if (d) return { n: +(d[1] + d[2] + d[3]), s: t };
    var num = t.replace(/[, ]/g, "").match(/^-?\d+(\.\d+)?/);
    if (num) {
      var v = parseFloat(num[0]);
      var unit = t.match(/\b(KB|MB|GB|TB)\b/i);
      if (unit) v *= { kb: 1, mb: 1e3, gb: 1e6, tb: 1e9 }[unit[1].toLowerCase()];
      return { n: v, s: t.toLowerCase() };
    }
    return { n: null, s: t.toLowerCase() };
  }

  function makeSortable(table) {
    var heads = table.querySelectorAll("thead th");
    var body = table.tBodies[0];
    heads.forEach(function (th, col) {
      th.classList.add("kb-sortable");
      th.title = "Sort by this column";
      th.addEventListener("click", function () {
        var dir = th.getAttribute("aria-sort") === "ascending" ? -1 : 1;
        heads.forEach(function (h) { h.removeAttribute("aria-sort"); });
        th.setAttribute("aria-sort", dir === 1 ? "ascending" : "descending");
        var rows = Array.prototype.slice.call(body.rows);
        rows.sort(function (a, b) {
          var x = cellValue(a.cells[col]), y = cellValue(b.cells[col]);
          if (x.n !== null && y.n !== null && x.n !== y.n) return (x.n - y.n) * dir;
          if (x.n !== null && y.n === null) return -1;
          if (x.n === null && y.n !== null) return 1;
          return x.s.localeCompare(y.s) * dir;
        });
        rows.forEach(function (r) { body.appendChild(r); });
      });
    });
  }

  function addFilter(table) {
    var box = document.createElement("input");
    box.type = "search";
    box.className = "kb-filter";
    box.placeholder = "Filter " + table.tBodies[0].rows.length + " rows…";
    box.setAttribute("aria-label", "Filter this table");
    var count = document.createElement("span");
    count.className = "kb-filter-count";
    var bar = document.createElement("div");
    bar.className = "kb-filter-bar";
    bar.appendChild(box);
    bar.appendChild(count);
    var anchor = table.closest(".md-typeset__scrollwrap") || table;
    anchor.parentNode.insertBefore(bar, anchor);
    box.addEventListener("input", function () {
      var words = box.value.toLowerCase().split(/\s+/).filter(Boolean);
      var shown = 0, rows = table.tBodies[0].rows;
      for (var i = 0; i < rows.length; i++) {
        var text = rows[i].textContent.toLowerCase();
        var ok = words.every(function (w) { return text.indexOf(w) !== -1; });
        rows[i].style.display = ok ? "" : "none";
        if (ok) shown++;
      }
      count.textContent = words.length ? shown + " of " + rows.length : "";
    });
  }

  function init() {
    document.querySelectorAll(".md-typeset table:not([data-kb])").forEach(function (t) {
      if (!t.tHead || !t.tBodies[0]) return;
      t.setAttribute("data-kb", "1");
      var named = t.tHead.textContent.trim() !== "";
      if (named) makeSortable(t);
      if (named && t.tBodies[0].rows.length >= 6 && !t.closest(".kb-nofilter")) addFilter(t);
    });
  }

  if (window.document$ && window.document$.subscribe) window.document$.subscribe(init);
  else if (document.readyState !== "loading") init();
  else document.addEventListener("DOMContentLoaded", init);
})();
