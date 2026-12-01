// ==Highlight== in a post, as in iA Writer: kramdown leaves the == as they are,
// and this script turns each pair into <mark> (its look is in assets/css/main.scss).
// A marker is exactly "==" ("===" stays text); the opening one stands before a letter,
// not a space, the closing one after, so "a == b" stays as it is. Both of a pair are
// children of the same element (a paragraph, a <strong>), and what lies between them,
// bold, links and footnote numbers included, goes into the mark. Code is left alone.
// The post layout puts this script inline right after the post, before its other
// scripts, and only when the post has "==" in it: with no request to wait for,
// the raw == are never shown. It runs once, in a few milliseconds at most.
(function () {
  var article = document.querySelector("article");
  if (!article || article.textContent.indexOf("==") < 0) return;

  var SKIP = "pre, code, kbd, samp, script, style, mark";
  var SPACE = /\s/;

  var walker = document.createTreeWalker(article, NodeFilter.SHOW_TEXT, {
    acceptNode: function (node) {
      return node.data.indexOf("==") >= 0 && !node.parentNode.closest(SKIP)
        ? NodeFilter.FILTER_ACCEPT
        : NodeFilter.FILTER_REJECT;
    }
  });
  var texts = [];
  while (walker.nextNode()) texts.push(walker.currentNode);

  // Each "==" becomes a text node of its own, in the order of the document;
  // one with spaces on both sides ("a == b") can neither open nor close and stays.
  var markers = [];
  var touched = [];
  texts.forEach(function (node) {
    var at = [];
    var run = /=+/g;
    var m;
    while ((m = run.exec(node.data))) {
      if (m[0].length !== 2) continue;
      var before = node.data.charAt(m.index - 1), after = node.data.charAt(m.index + 2);
      if (before && after && SPACE.test(before) && SPACE.test(after)) continue;
      at.push(m.index);
    }
    if (at.length) touched.push(node.parentNode);
    var found = [];
    for (var i = at.length - 1; i >= 0; i--) {
      var marker = node.splitText(at[i]);
      marker.splitText(2);
      found.unshift(marker);
    }
    markers.push.apply(markers, found);
  });

  // The character next to a marker, from the text beside it (splitting leaves empty
  // text nodes, they are passed over); an element beside it counts as a letter.
  function beside(node, way) {
    do node = node[way]; while (node && node.nodeType === 3 && node.data === "");
    return node;
  }
  function opens(marker) {
    var next = beside(marker, "nextSibling");
    return !!next && (next.nodeType !== 3 || !SPACE.test(next.data.charAt(0)));
  }
  function closes(marker) {
    var prev = beside(marker, "previousSibling");
    return !!prev && (prev.nodeType !== 3 || !SPACE.test(prev.data.charAt(prev.data.length - 1)));
  }

  var open = null;
  markers.forEach(function (marker) {
    if (open && open.parentNode === marker.parentNode && closes(marker)) {
      var mark = document.createElement("mark");
      while (open.nextSibling !== marker) mark.appendChild(open.nextSibling);
      open.parentNode.replaceChild(mark, open);
      marker.remove();
      open = null;
    } else if (opens(marker)) {
      open = marker;
    }
  });

  // Glue back the pieces of text that were cut and stayed apart.
  touched.forEach(function (parent) { parent.normalize(); });
})();
