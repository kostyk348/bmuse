<p align="center"><img src="docs/icon.svg" width="88" height="88" alt="bmuse icon"></p>

<p align="center"><img src="docs/banner.svg" alt="bmuse" width="100%"></p>

<p align="center"><img src="docs/badge-blood.svg" alt="Blood 0.0.28"> <img src="docs/badge-version.svg" alt="version 0.1.0"> <img src="docs/badge-license.svg" alt="MIT"> <img src="docs/badge-deps.svg" alt="std only"> <img src="docs/badge-tests.svg" alt="tests green"></p>

# bmuse

**Lost Tech Museum static site generator in Blood — data/*.json → HTML + search index. Zero Python, zero dependencies (std only).**

`bmuse` is a single native binary (Blood 0.0.28) that reads the museum archive (`data/*.json`) and builds a complete static site: a hub page, one page per digest with every entry anchored at `#c-<id>`, and a search page with a prebuilt JSON index. It replaces the Python site build (`scripts/build.py` + `scripts/machine.py`) for the digest pages.

## Demo

<p align="center"><img src="docs/demo.svg" alt="bmuse terminal demo" width="100%"></p>

<p align="center"><img src="docs/flow.svg" alt="bmuse pipeline" width="100%"></p>

## Build

```sh
blood check .
blood test
blood build bmuse.main -o target/bmuse
```

No dependencies: `package.blood` declares none — only Blood's `std` (`std.json`, `std.sys.Fs`, `std.text`).

## Usage

```sh
bmuse build  [--museum DIR] [--out DIR] [--repo OWNER/NAME]    # generate the static site (default out: ./site)
bmuse search QUERY [--museum DIR] [--digest SLUG] [--limit N]  # full-text search over the archive
bmuse check  [--museum DIR]                                    # validate data/*.json
bmuse help | --version
```

`--museum` defaults to `$MUSEUM_DIR`, else `~/.hermes/profiles/libraressa/workspace/lost-tech-museum`.

Output of `build`:

| File | Content |
| --- | --- |
| `index.html` | hub: archive totals + one card per digest (title, subtitle, entries, pitches, date) |
| `digests/<slug>/index.html` | digest page: pitches («Что вернуть»), then every entry as `<article class="card" id="c-<id>">` with what / why / death / now / pitch / quote / sources |
| `search.html` | static search page (fetches `search.json`, filters client-side, links to `digests/<slug>/index.html#c-<id>`) |
| `search.json` | `[{d, t, id, n, x, u}]` — digest slug/title, entry id/name, searchable text, relative URL |

### Real output

```sh
$ bmuse check
ok: 3 digests, 83 entries, 0 problems

$ bmuse build --out /tmp/bmuse-site
built 6 files, 83 entries -> /tmp/bmuse-site

$ bmuse search multicast --limit 2
ipmulticast — IP multicast и MBone — групповая доставка [rfc-graveyard] (score 7, match: name)
  IP multicast и MBone — групповая доставка
rsvp — RSVP / IntServ — резервирование на каждый поток [rfc-graveyard] (score 2, match: why)
  …ает получатель, а не отправитель — верная модель и для multicast, и для оплаты трафика.

$ bmuse search "документ" --limit 2
pdf-translate — pdf-translate [portfolio-review] (score 6, match: why)
  Ключевая проблема машинного перевода документов — не текст, а вёрстка: чертежи и техдокументация расползают…
doc-generator — doc-generator [portfolio-review] (score 4, match: what)
  Офлайн-генератор официальных документов: исходящие письма, служебные записки и бланки по ГОСТ Р 7.0.97–2025 — ав…
```

The build is deterministic: two runs over the same data produce byte-identical output (`diff -r` in `scripts/smoke.sh`), so it can run in CI without noise.

## How it works

```
bmuse (one binary, std only)
  ├─ data.blood    Entry/Digest/Src/Pitch as @derive(std.Json) structs; load_museum (data/*.json,
  │                audit files skipped), validate (required fields, duplicate ids), search
  │                (name 3, what/why/pitch/nature/missing 2, death/now/years/id/cluster 1; UTF-8-safe snippets)
  ├─ render.blood  html_escape, Markdown subset (`code`, **bold**, paragraphs), built-in templates
  │                (CSS inline), render_index / render_digest / render_search_page / search_json
  └─ main.blood    build | search | check | help
```

- **Data is typed**: `@derive(std.Json)` decodes `data/*.json` into `Digest { slug, title, subtitle, generated, pitches, entries }`; entry fields cover both digest kinds (lost ideas: `what/why/death/now/pitch/quote`; portfolio: `value/ready/nature/missing/state/cluster/stars`); unknown fields are ignored, missing `Vec`/`Option` keys default to empty.
- **Markdown**: the data currently contains plain text; the renderer supports paragraphs, `` `code` `` and `**bold**` and escapes HTML. Headings, lists, tables, links are not rendered (no entry in the archive uses them).
- **Search index** is built at generation time; `search.html` is a 40-line vanilla JS page with no dependencies, works from any static server (or `file://` only if the browser allows `fetch` of local JSON — use a static server).

## Limits and boundaries

- This generator builds the **digest site** (hub, digest pages, search). It does not yet generate what `scripts/build.py` + `machine.py` also produce: `en/` translations, `stacks/` pages, `provenance/`, `docs/`, `feed.xml`, `sitemap.xml`, `robots.txt`, `api/entries.{json,csv}`, `museum.bib`. Those stay in the Python scripts until ported; `bmuse` does not overwrite them.
- `bmuse` does not fetch or verify external links or quotes (that is `audit_links.py` / `quotes.py` work).
- The hub lede and templates are built in (Russian UI); there is no template override yet.
- 10 unit tests (`blood test`) + `scripts/smoke.sh` against the real museum checkout (check, build, anchors, search, deterministic rebuild, broken archive rejected).

## Provenance

Grew from the Lost Tech Museum archive (`kostyk348/lost-tech-museum`, data by Archivessa) and the standing rule of this workspace: no Python in the pipeline — a static site generator in Blood that turns the same `data/*.json` into pages without a runtime.

## License

MIT — see [LICENSE](LICENSE).
