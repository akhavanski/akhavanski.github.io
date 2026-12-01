# Checks for ==highlight== in posts, run by check-highlight.sh.
# Builds a copy of the repository with the post from .claude/fixtures/highlight/ in a temp folder,
# serves it over WEBrick and opens the post in WebKit (webprobe).
# Each check is `check "name" do … end`; it fails by raising Fail (see `ok`).
require "json"
require "fileutils"
require "open3"
require "nokogiri"
require "webrick"

ROOT = ENV.fetch("BLOG_DIR")
CACHE = ENV.fetch("CACHE")
WORK = ENV.fetch("WORK")
PROBE = ENV.fetch("PROBE")
FIXTURE = "/2026-01-01-highlight-fixture.html"
# A post without == (it must not load highlight.js).
PLAIN = "/2026-11-27-on-the-universality-of-solutions.html"
# The median run of highlight.js over the big synthetic article, ms (see the spec, "Скорость и память").
BUDGET_MS = 5

class Fail < StandardError; end

def ok(cond, msg)
  raise Fail, msg unless cond
end

def site
  $site ||= begin
    src = File.join(WORK, "src")
    dest = File.join(WORK, "site")
    FileUtils.mkdir_p(src)
    system("rsync", "-a", "--exclude=.git", "--exclude=_site", "--exclude=.jekyll-cache",
           "--exclude=.superpowers", "#{ROOT}/", "#{src}/") or raise "rsync failed"
    FileUtils.cp(Dir[File.join(ROOT, ".claude", "fixtures", "highlight", "*.md")], File.join(src, "_posts"))
    out, st = Open3.capture2e("bundle", "exec", "jekyll", "build", "--source", src,
                              "--config", "#{src}/_config.yml,#{CACHE}/_config.local.yml",
                              "--destination", dest)
    raise "jekyll build failed: #{out.lines.last(6).join}" unless st.success?
    dest
  end
end

def page(path)
  file = File.join(site, path)
  ok(File.exist?(file), "no #{path}")
  Nokogiri::HTML(File.read(file))
end

def base_url
  $base_url ||= begin
    server = WEBrick::HTTPServer.new(Port: 0, DocumentRoot: site, AccessLog: [], Logger: WEBrick::Log.new(File::NULL))
    Thread.new { server.start }
    "http://127.0.0.1:#{server.config[:Port]}"
  end
end

def probe(path, js, width = 1200)
  out, err, st = Open3.capture3(PROBE, base_url + path, width.to_s, "900", js)
  raise Fail, "webprobe failed: #{err.strip}" unless st.success?
  JSON.parse(out)
end

CHECKS = {}
def check(name, &block)
  CHECKS[name] = block
end

MARKS_JS = <<~JS
  (() => {
    const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
    const text = el => el ? el.textContent : null;
    const inline = $$('#inline mark');
    return {
      simple: $$('#simple mark').map(text),
      simpleText: text($('#simple')),
      inlineCount: inline.length,
      inlineHas: inline[0] ? ['strong', 'em', 'a'].filter(s => inline[0].querySelector(s)) : [],
      untouchedMarks: $$('#untouched mark').length,
      untouchedText: text($('#untouched')),
      codeMarks: $$('code mark, pre mark').length,
      pre: text($('pre')),
      h2: text($('h2 mark')),
      toc: $$('.toc-sheet').map(text).join(' '),
      ru: text($('#ru mark')),
      quote: $$('blockquote mark').map(text),
      list: $$('article ul li mark').map(text),
      noteMarks: $$('.sidenote mark').map(text),
      refInMark: !!$('#noted mark .fn-ref'),
      // A side note inside a mark breaks it around the opened note on a narrow screen.
      notesInMarks: $$('.sidenote').filter(s => s.parentElement.closest('mark')).length,
    };
  })()
JS

check "marks" do
  r = probe(FIXTURE, MARKS_JS)
  ok(r["simple"] == ["simple"], "#simple marks: #{r['simple'].inspect}")
  ok(!r["simpleText"].include?("=="), "#simple still has ==: #{r['simpleText']}")
  ok(r["inlineCount"] == 1, "#inline has #{r['inlineCount']} marks, not 1")
  ok(r["inlineHas"] == %w[strong em a], "the mark in #inline holds #{r['inlineHas'].inspect}, not strong, em, a")
  ok(r["untouchedMarks"].zero?, "#untouched has #{r['untouchedMarks']} marks")
  ok(r["untouchedText"].strip == "Code a == b, prose a == b, ===three=== and ==open without close.",
     "#untouched text changed: #{r['untouchedText']}")
  ok(r["codeMarks"].zero?, "#{r['codeMarks']} marks in code")
  ok(r["pre"].to_s.include?("a == b"), "the code block lost a == b: #{r['pre'].inspect}")
  ok(r["h2"] == "heading", "h2 mark: #{r['h2'].inspect}")
  ok(r["toc"].include?("A heading mark") && !r["toc"].include?("=="), "the table of contents: #{r['toc'].inspect}")
  ok(r["ru"] == "текст", "#ru mark: #{r['ru'].inspect}")
  ok(r["quote"] == ["mark"], "blockquote marks: #{r['quote'].inspect}")
  ok(r["list"] == ["item"], "list marks: #{r['list'].inspect}")
  ok(r["noteMarks"].include?("its own mark"), "side note marks: #{r['noteMarks'].inspect}")
  ok(r["refInMark"], "the footnote number in #noted is not inside the mark")
  ok(r["notesInMarks"].zero?, "#{r['notesInMarks']} side notes stand inside a mark")
end

check "style" do
  r = probe(FIXTURE, <<~JS)
    (() => {
      const m = document.querySelector('#simple mark');
      if (!m) return null;
      const cs = getComputedStyle(m);
      return { bg: cs.backgroundColor, radius: cs.borderTopLeftRadius,
               clone: cs.boxDecorationBreak || cs.webkitBoxDecorationBreak, color: cs.color,
               p: getComputedStyle(m.parentElement).color };
    })()
  JS
  ok(r, "no mark in #simple")
  ok(r["bg"] == "rgb(255, 229, 150)", "mark background #{r['bg']}")
  ok(r["radius"] == "3px", "mark radius #{r['radius']}")
  ok(r["clone"] == "clone", "mark box-decoration-break #{r['clone'].inspect}")
  ok(r["color"] == r["p"], "mark text colour #{r['color']}, the paragraph's #{r['p']}")
end

check "no_script_without_marks" do
  srcs = ->(path) { page(path).css("script[src]").map { |s| s["src"] } }
  ok(srcs.(PLAIN).none? { |s| s.include?("highlight.js") }, "#{PLAIN} loads highlight.js")
  fixture = srcs.(FIXTURE)
  at = fixture.index { |s| s.include?("highlight.js") }
  ok(at, "the fixture does not load highlight.js")
  %w[notes.js toc.js].each do |other|
    i = fixture.index { |s| s.include?(other) }
    ok(i && at < i, "highlight.js is not before #{other}: #{fixture.inspect}")
  end
end

check "excerpts" do
  found = Dir[File.join(site, "*.html")].flat_map do |file|
    Nokogiri::HTML(File.read(file)).css("a.post-excerpt").select { |a| a["href"].to_s.end_with?(FIXTURE) }
  end
  ok(found.any?, "no excerpt of the fixture in any list")
  found.each { |a| ok(!a.text.include?("=="), "an excerpt has ==: #{a.text.strip}") }
  ok(found.all? { |a| a.text.include?("Plain simple mark.") }, "the excerpt lost its words: #{found.map(&:text).inspect}")
end

# The big article: 1000 paragraphs of about 120 characters (three times the longest post),
# 150 of them with two highlights (one with bold inside), and 20 code blocks with ==.
PERF_JS = <<~JS
  (async () => {
    const src = await (await fetch('/assets/js/highlight.js')).text();
    const parts = [];
    for (let i = 0; i < 1000; i++) {
      parts.push(i % 20 < 3
        ? `<p>Paragraph ${i} has ==one mark== and ==another <strong>bold</strong> one== in the middle of a sentence of words.</p>`
        : `<p>Paragraph ${i} is plain text of about the same length as the others, a == b stays as it is here.</p>`);
      if (i % 50 === 0) parts.push(`<pre><code>if (a == b) { c = ==d== }</code></pre>`);
    }
    const html = '<article>' + parts.join('') + '</article>';
    const times = [];
    let marks = 0, pre = true;
    for (let run = 0; run < 5; run++) {
      document.body.innerHTML = html;
      const t = performance.now();
      new Function(src)();
      times.push(performance.now() - t);
      marks = document.querySelectorAll('article mark').length;
      pre = [...document.querySelectorAll('pre')].every(p => p.textContent === 'if (a == b) { c = ==d== }');
    }
    times.sort((a, b) => a - b);
    return { median: times[2], times, marks, pre };
  })()
JS

check "perf" do
  r = probe(FIXTURE, PERF_JS)
  puts "  perf: median #{r['median'].round(2)} ms (#{r['times'].map { |t| t.round(2) }.join(', ')}), budget #{BUDGET_MS} ms"
  ok(r["marks"] == 300, "#{r['marks']} marks in the big article, not 300")
  ok(r["pre"], "a code block in the big article changed")
  ok(r["median"] <= BUDGET_MS, "median #{r['median'].round(2)} ms, budget #{BUDGET_MS} ms")
end

names = ARGV.empty? ? CHECKS.keys : ARGV
unknown = names - CHECKS.keys
abort "unknown checks: #{unknown.join(', ')}" unless unknown.empty?
failed = 0
names.each do |name|
  begin
    CHECKS[name].call
    puts "PASS #{name}"
  rescue Fail => e
    failed += 1
    puts "FAIL #{name}: #{e.message}"
  rescue StandardError => e
    failed += 1
    puts "FAIL #{name}: #{e.class}: #{e.message.lines.first(8).join.strip}"
  end
end
exit(failed.zero? ? 0 : 1)
