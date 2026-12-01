// Footnotes in a post, set in the margin like Tufte's side notes:
// text[^name] and [^name]: Note. — a small grey number in the text,
// the same number before the note.
// On a wide screen the note stands in the right column, level with its line;
// on a narrow one it is hidden and a tap on the number opens it under the line,
// and all the notes are also listed at the end of the post, before the sources.
// The post layout loads this script only when the post has a footnote.
(function () {
  var wide = window.matchMedia("(min-width: 72rem)");
  var pairs = [];

  // The note goes after the punctuation right behind the marked text,
  // so on a phone a full stop is not left alone under the opened note.
  // A number that ends a ==highlight== (only punctuation after it) puts its note
  // after the highlight: inside, the opened note would leave an empty sliver of
  // the mark under it. A number in the middle keeps its note right after itself,
  // the mark simply breaks around the opened note.
  var TRAIL = /^[\s.,;:!?…)\]»”’]*$/;
  function endsMark(ref) {
    var mark = ref.closest("mark");
    if (!mark) return null;
    for (var n = ref; n !== mark; n = n.parentNode) {
      for (var s = n.nextSibling; s; s = s.nextSibling) {
        if (s.nodeType !== 3 || !TRAIL.test(s.data)) return null;
      }
    }
    return mark;
  }

  function insertAfter(ref, note) {
    ref = endsMark(ref) || ref;
    var next = ref.nextSibling;
    if (next && next.nodeType === 3) {
      var punct = next.data.match(/^[.,;:!?…)\]»”’]+/);
      if (punct) ref = next.splitText(punct[0].length).previousSibling;
    }
    ref.after(note);
  }

  function makeNote(kind, id) {
    var note = document.createElement("span");
    note.className = "sidenote sidenote-" + kind;
    note.id = id;
    note.setAttribute("role", "note");
    return note;
  }

  function link(trigger, note) {
    trigger.tabIndex = 0;
    trigger.setAttribute("role", "button");
    trigger.setAttribute("aria-controls", note.id);
    pairs.push({ trigger: trigger, note: note });
  }

  // Footnotes: the note takes the text from the list at the end, which then goes.
  document.querySelectorAll("a.footnote").forEach(function (a) {
    var item = document.getElementById(decodeURIComponent(a.hash.slice(1)));
    if (!item) return;
    var sup = a.closest("sup") || a;
    var n = a.textContent;
    var ref = document.createElement("span");
    ref.className = "fn-ref";
    ref.textContent = n;
    ref.setAttribute("aria-label", "Note " + n);
    sup.replaceWith(ref);

    var note = makeNote("footnote", "fn-note-" + n);
    note.appendChild(document.createElement("span")).className = "fn-n";
    note.firstChild.textContent = n;
    item.querySelectorAll(".reversefootnote").forEach(function (back) { back.remove(); });
    Array.prototype.forEach.call(item.children, function (block, j) {
      if (j) note.appendChild(document.createTextNode(" "));
      while (block.firstChild) note.appendChild(block.firstChild);
    });
    // The non-breaking space kramdown leaves before the way back.
    if (note.lastChild && note.lastChild.nodeType === 3) {
      note.lastChild.data = note.lastChild.data.replace(/[\s ]+$/, "");
    }
    insertAfter(ref, note);
    link(ref, note);
  });

  var list = document.querySelector(".footnotes");
  if (list) list.remove();

  if (!pairs.length) return;

  // On a narrow screen the notes are also listed at the end of the post,
  // before the sources, so they can be read without tapping.
  var end = document.createElement("div");
  end.className = "notes-end";
  var ol = end.appendChild(document.createElement("ol"));
  pairs.forEach(function (pair) {
    var li = ol.appendChild(document.createElement("li"));
    li.innerHTML = pair.note.innerHTML;
  });
  (document.querySelector("article h2#sources, article h2#источники") ||
    document.querySelector(".post-signature")).before(end);

  function setOpen(pair, open) {
    pair.open = open;
    pair.note.classList.toggle("open", open);
    pair.trigger.classList.toggle("open", open);
    pair.trigger.setAttribute("aria-expanded", String(open || wide.matches));
  }

  function toggle(pair) {
    if (!wide.matches) setOpen(pair, !pair.open);
  }

  function light(pair, on) {
    pair.trigger.classList.toggle("lit", on);
    pair.note.classList.toggle("lit", on);
  }

  pairs.forEach(function (pair) {
    setOpen(pair, false);
    pair.trigger.addEventListener("click", function () { toggle(pair); });
    pair.trigger.addEventListener("keydown", function (e) {
      if (e.key === "Enter" || e.key === " ") {
        e.preventDefault();
        toggle(pair);
      }
    });
    [pair.trigger, pair.note].forEach(function (el) {
      el.addEventListener("mouseenter", function () { light(pair, true); });
      el.addEventListener("mouseleave", function () { light(pair, false); });
    });
  });

  wide.addEventListener("change", function () {
    pairs.forEach(function (pair) { setOpen(pair, pair.open); });
  });
})();
