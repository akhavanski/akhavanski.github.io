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
