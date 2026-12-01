---
layout: post
title: "Highlight fixture"
date: 2026-01-01 12:00
tags: [Test]
---

Plain ==simple== mark.
{: #simple}

A ==mark with **bold**, *italic* and [a link](https://example.com)== in one.
{: #inline}

Code `a == b`, prose a == b, ===three=== and ==open without close.
{: #untouched}

Footnote inside ==a mark[^n]== here.
{: #noted}

Lead ==first[^a] then many more words of a highlight that goes on and on over several lines of the column, long enough to wrap on a phone and on a wide screen alike== tail.
{: #middle}

Two ==notes[^b] in one[^c]== mark.
{: #two}

## A ==heading== mark

Text under the first heading.

## Second heading

<p lang="ru" id="ru">Русский ==текст== тут.</p>

```js
if (a == b) {}
```

> Quote with ==mark== inside.

- list ==item==

[^n]: A note with ==its own mark==.
[^a]: The note of a number in the middle of a highlight.
[^b]: The first of two notes in one highlight.
[^c]: The second of two notes in one highlight.
