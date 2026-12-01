# Выделение `==текст==` — план

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `==текст==` в постах сайта и в превью шаблона iA Writer выводится как `<mark>` в стиле B.

**Architecture:** `assets/js/highlight.js` один раз при загрузке поста превращает пары `==` в `<mark>`. `_layouts/post.html` подключает его сразу после `</article>`, только если в тексте есть `==`. Стиль в `assets/css/main.scss`, тот же стиль в `ia-writer/akh.cx.iatemplate/Contents/Resources/style.css`. Описания постов в списках чистит `_includes/posts.html`.

**Tech Stack:** Jekyll (GitHub Pages, kramdown), чистый JS (ES5, как остальные скрипты сайта), SCSS. Проверка: Ruby + Nokogiri + WEBrick + `.claude/webprobe.swift` (WebKit), как в `.claude/check-czerepaha.rb`.

**Spec:** `docs/superpowers/specs/2026-12-01-highlight-design.md`

## Global Constraints

- Стиль `mark`: `background: #ffe596; border-radius: 0.15em; padding: 0.05em 0.1em; color: inherit; -webkit-box-decoration-break: clone; box-decoration-break: clone;`
- Маркер — ровно `==`; `===` и длиннее — текст. Открывающий — перед непробельным символом, закрывающий — после непробельного. Пара — только у детей одного родителя.
- Пропускать текст внутри `pre, code, kbd, samp, script, style, mark`.
- Бюджет: ≤ 5 мс (медиана 5 прогонов в WebKit) на статье около 120 КБ текста с 300 выделениями.
- Пост без `==` не грузит `highlight.js`.
- В начале каждого нового файла — комментарий о том, что он делает (правило `CLAUDE.md`). Комментарии в коде по-английски, как во всём проекте.
- Тёмная тема сайта не трогается.

## Review Focus

1. `==` вокруг текста со ссылкой и номером сноски: notes.js вставляет заметку после номера внутрь `<mark>`, на полях заметка не должна получить жёлтый фон. Тест: `.sidenote` не внутри `mark`, либо её фон прозрачный.
2. Нечётное число `==` в абзаце (`==a ==b== c`): первая годная пара выделяется, лишний знак остаётся текстом, без исключений. Покрыто абзацем `#untouched` и правилом «перед непробельным».
3. Перенос выделения на две строки и выравнивание по ширине: поля `0.1em` не должны сдвигать текст за правый край. Проверяет QA глазами по чек-листу.
4. Русский пост: Hyphenopoly переносит слова внутри `<mark>`. Тест: `mark` в русском абзаце есть после загрузки, текст не потерян.
5. Заголовок с `==`: оглавление и якорь получают текст без `==`. Тест: в `.toc` нет `==`.

---

### Task 1: `==` на сайте

**Files:**
- Create: `.claude/check-highlight.sh`, `.claude/check-highlight.rb`, `.claude/fixtures/highlight/2026-01-01-highlight-fixture.md`
- Create: `assets/js/highlight.js`
- Modify: `_layouts/post.html` (после `</article>`), `assets/css/main.scss` (после блока `ol.sources li:target`), `_includes/posts.html:140` (`| strip_html | remove: "=="`), `CLAUDE.md` (раздел «Выделение» после «Цитаты», `highlight` в списке `assets/js`)

**Interfaces:**
- Produces: `assets/js/highlight.js` — IIFE без глобальных имён: запускается при подключении, ищет `document.querySelector("article")`. Проверка производительности запускает исходник файла через `new Function(src)()` на синтетической `<article>`.

- [ ] **Step 1: Фикстура.** Пост `Highlight fixture` (дата `2026-01-01 12:00`, `tags: [Test]`) с абзацами и id через `{: #id}`:
  - `#simple`: `Plain ==simple== mark.`
  - `#inline`: `A ==mark with **bold**, *italic* and [a link](https://example.com)== in one.`
  - `#untouched`: `` Code `a == b`, prose a == b, ===three=== and ==open without close. ``
  - `#noted`: `Footnote inside ==a mark[^n]== here.`
  - `## A ==heading== mark` и `## Second heading` (чтобы загрузился toc.js);
  - `<p lang="ru" id="ru">Русский ==текст== тут.</p>`;
  - блок ` ```js ` с `if (a == b) {}`; `> Quote with ==mark== inside.`; `- list ==item==`;
  - `[^n]: A note with ==its own mark==.`
- [ ] **Step 2: Проверка.** `check-highlight.sh` настраивает окружение, как первые 40 строк `check-czerepaha.sh`, и запускает `check-highlight.rb`. Тот копирует репозиторий rsync во временную папку, кладёт фикстуру в `_posts`, собирает Jekyll, раздаёт WEBrick'ом и печатает `PASS name` / `FAIL name: reason`. Проверки:
  - `marks` (webprobe, ширина 1200): `#simple mark` с текстом `simple`, в абзаце нет `==`. В `#inline` ровно один `mark`, в нём `strong`, `em`, `a`. В `#untouched` нет `mark`, текст абзаца не изменился (`a == b` и `===three===` на месте). В `pre` есть `a == b`, в `code` нет `mark`. `h2 mark` — `heading`, в `.toc` нет `==`. `#ru mark` — `текст`. В `blockquote mark` и `li mark` по одному. В заметке сноски есть `mark` с текстом `its own mark`. Номер сноски `#noted` — внутри `mark`. У `.sidenote` нет жёлтого фона.
  - `style`: у `mark` вычисленные `background-color` = `rgb(255, 229, 150)`, `border-top-left-radius` = `3px`, `box-decoration-break` (или `-webkit-`) = `clone`.
  - `no_script_without_marks`: в собранном `2026-11-27-on-the-universality-of-solutions.html` нет `highlight.js`, в фикстуре есть, и стоит раньше `notes.js` и `toc.js`.
  - `excerpts`: в `blog.html` у описания фикстуры нет `==`.
  - `perf`: в WebKit `fetch('/assets/js/highlight.js')`, 5 раз `document.body.innerHTML = '<article>…</article>'` (1000 абзацев около 120 символов, в 150 из них по два выделения, одно с `<strong>`; 20 `<pre>` с `a == b`), замер `new Function(src)()`. Медиана ≤ 5 мс, `mark` ровно 300, `pre` не тронуты.
- [ ] **Step 3: Проверка падает.** `bash .claude/check-highlight.sh` → `FAIL marks`, `FAIL style`, `FAIL perf` (файла нет).
- [ ] **Step 4: `assets/js/highlight.js`.** Алгоритм:
  1. Нет `article` или в `article.textContent` нет `==` — выход.
  2. `TreeWalker` по текстовым узлам `article` с фильтром: в узле есть `==` и `!parentElement.closest(SKIP)`.
  3. В каждом узле найти `/=+/g`, взять только длину 2, разрезать `splitText` с конца, чтобы каждый маркер стал отдельным узлом `"=="`. Список маркеров — в порядке документа.
  4. Пары: `open = null`. Для маркера `m`: если `open` есть, `open.parentNode === m.parentNode` и `m` может закрывать (предыдущий соседний текст кончается непробельным символом), то обернуть узлы между ними в `<mark>`, маркеры убрать, `open = null`. Иначе если `m` может открывать (следующий сосед — элемент или текст, который начинается с непробельного) — `open = m`.
  5. `article.normalize()`.
- [ ] **Step 5: Подключение и стиль.** В `post.html` сразу после `</article>`: `{%- if content contains "==" %}<script src="{{ "/assets/js/highlight.js" | relative_url }}"></script>{%- endif %}` с комментарием Liquid, как у соседних скриптов. В `main.scss` — блок `mark` из Global Constraints с комментарием. В `posts.html` — `remove: "=="` после `strip_html` и упомянуть это в комментарии над ним (строка 110).
- [ ] **Step 6: Проверка проходит.** `bash .claude/check-highlight.sh` → все `PASS`.
- [ ] **Step 7: `CLAUDE.md`.** Раздел «Выделение»: синтаксис `==текст==`, вид, что делает `assets/js/highlight.js`, что код не трогается, `==` в описаниях вырезает `_includes/posts.html`, в RSS и описании для поисковиков `==` остаётся. Плюс `highlight` в списке скриптов `assets/js` и `check-highlight.sh` рядом с проверками раздела.
- [ ] **Step 8: Коммит** в ветку `highlight`.

### Task 2: шаблон iA Writer

**Files:**
- Modify: `ia-writer/akh.cx.iatemplate/Contents/Resources/style.css` (после блока цитат)

- [ ] **Step 1:** Тот же блок `mark`, что на сайте, но `color: #111` вместо `inherit`: в ночном режиме iA текст светлый, на жёлтом его не прочесть.
- [ ] **Step 2: Проверка.** Страница в scratchpad с `style.css` шаблона и абзацем с `<mark>`. Снимок headless Chrome (`--screenshot`) без класса и с `class="night-mode"` на `<html>`: фон `mark` жёлтый, текст тёмный в обоих режимах.
- [ ] **Step 3: Коммит** в ветку `highlight`.

После задач — ревью субагентом `code-reviewer`, QA субагентом `qa`, итоги в спеку, затем слияние в `main` и пуш.
