# yard-gfm

[![Ruby](https://github.com/kigster/yard-gfm/actions/workflows/main.yml/badge.svg)](https://github.com/kigster/yard-gfm/actions/workflows/main.yml) [![Docs](https://github.com/kigster/yard-gfm/actions/workflows/docs.yml/badge.svg)](https://kigster.github.io/yard-gfm/) ![coverage](docs/badges/coverage_badge.svg) [![Gem Version](https://badge.fury.io/rb/yard-gfm.svg)](https://badge.fury.io/rb/yard-gfm) [![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.txt)

A README written for GitHub loses its alert boxes and its images on a YARD site; this YARD plugin gives them back.

> [!TIP]
> This box is a GitHub alert. On [the gem's own YARD site](https://kigster.github.io/yard-gfm/) it renders the same way, because that site is built with this plugin.

![Before and after: a README's alerts and images on a YARD site, without and with yard-gfm](docs/img/before-after.png)

## Install

Add the gem to the `Gemfile` of the project whose documentation you build:

```ruby
group :development do
  gem "yard-gfm"
end
```

Then run `bundle install`.

## Usage

Add one line, `--plugin gfm`, to the project's `.yardopts`:

```text
--plugin gfm
--markup markdown
--readme README.md
lib/**/*.rb
-
CHANGELOG.md
```

`yard doc`, `bundle exec yard doc` and a `YARD::Rake::YardocTask` all read `.yardopts`, so each of them now loads the plugin. YARD turns `--plugin gfm` into `require "yard-gfm"`, which is why the gem has that name.

To load it for one run only, pass the flag on the command line instead: `yard doc --plugin gfm`.

## What it does

### GitHub alerts

GitHub renders these five blockquotes as colored boxes with an icon and a title:

```markdown
> [!NOTE]
> Useful information that users should know, even when skimming.

> [!TIP]
> Helpful advice for doing things better or more easily.

> [!IMPORTANT]
> Key information users need to know to achieve their goal.

> [!WARNING]
> Urgent info that needs immediate user attention to avoid problems.

> [!CAUTION]
> Advises about risks or negative outcomes of certain actions.
```

YARD renders them as plain blockquotes that start with the literal text `[!NOTE]`. With the plugin, they come out as GitHub's own markup, with the same class names and the same Octicons, plus a stylesheet that fits YARD's default theme:

```html
<div class="markdown-alert markdown-alert-note">
  <p class="markdown-alert-title"><svg class="octicon octicon-info" ...></svg>Note</p>
  <p>Useful information that users should know, even when skimming.</p>
</div>
```

- It works on the rendered HTML, so it does not depend on the markdown provider: YARD's built-in one, redcarpet, kramdown or commonmarker. The specs run it behind the first three.
- It applies to everything YARD renders as HTML: the README, every other extra file, and docstrings.
- The marker is case-insensitive (`[!note]` works). As on GitHub, it must end its line: `> [!NOTE] Text` on one line stays an ordinary blockquote.
- A blockquote with no marker, and a blockquote nested inside another one, are left exactly as they were.

> [!NOTE]
> Redcarpet merges blockquotes that are separated only by a blank line into one. The plugin splits such a blockquote at each marker, so a quote followed by an alert renders as both. An alert followed by a plain quote, with only a blank line between them, still renders the quote inside the alert. Put any other line between them, or use another markdown provider.

### README images

An image in a README is usually a path into the repository: `![demo](docs/img/demo.gif)` or `<img src="docs/img/logo.png">`. GitHub shows it; a YARD site does not, because `yard doc` never copies it into the output directory.

The plugin copies every such image into the output directory under the same path, so the page that shows the README finds it:

- It reads the README and every other extra file (those after `-` in `.yardopts`). No `--asset` line per image is needed.
- A path is resolved as GitHub resolves it, relative to the file that references it. When a file in a subdirectory (`docs/guide.md`) shows `img/chart.png`, the image is copied to `docs/img/chart.png` and the `src` is rewritten to match, because YARD renders every extra file at the top of the output directory.
- Absolute URLs, protocol-relative `//host/...` URLs, `data:` URIs, anchors and site-absolute `/paths` are left alone.
- A missing image is a warning, never a failed build.
- `yard server` gets no copies: it renders pages on request and has no output directory to copy into. Its start page also routes a repository-relative image URL such as `/docs/img/a.png` to its own `/docs/` handler, so check images with `yard doc`.

> [!IMPORTANT]
> Nothing outside the project root is ever copied: a path that climbs out with `..` and a symlink that points out are both refused with a warning. Only files with an image extension (`.png`, `.jpg`, `.jpeg`, `.gif`, `.svg`, `.webp`, `.avif`, `.apng`, `.bmp`, `.ico`, `.tif`, `.tiff`) are copied, so a stray `<img src=".env">` cannot publish a secret. The checks run on the symlink's target, so `docs/img/logo.png -> ../../.env` is refused too. Files over 50 MB are refused as well.

## What it does not do

- **Relative links between files.** `[changes](CHANGELOG.md)` still points at `CHANGELOG.md`, which does not exist on the site. [yard-relative_markdown_links](https://github.com/haines/yard-relative_markdown_links) turns such links into links to `file.CHANGELOG.html`; it is a separate plugin, loaded with its own `--plugin relative_markdown_links` line.
- **Dark mode.** YARD's default theme is light, so the alert colors are GitHub's light theme.
- **`<picture>` and `srcset`.** Only an `<img>` element's `src` is copied.
- **Images in docstrings.** Pages for namespaced classes live in subdirectories of the output, where a repository-relative path would not resolve, so docstring images are not copied.

## How it plugs into YARD

```mermaid
flowchart LR
  Y[".yardopts: --plugin gfm"] --> R["require 'yard-gfm'"]
  R --> T["Engine.register_template_path"]
  R --> E["Template.extra_includes: HtmlifyExtension"]
  E --> A["htmlify, then AlertRenderer: alerts on every HTML page"]
  T --> L["layout/html/setup.rb: stylesheets and diskfile"]
  L --> C["css/yard-gfm.css on every page"]
  L --> P["ImagePublisher: copies an extra file's images into the output"]
```

- `YARD::GFM` is the facade. The template overrides call it and nothing behind it.
- `AlertRenderer` turns alert blockquotes in HTML into alerts; `Alert` holds the five kinds, their titles and their icons.
- `ImagePublisher` finds `<img>` tags and copies their files; `ImageSource` classifies one `src`; `ProjectFile` resolves a path and enforces the project root.

The API documentation is at <https://kigster.github.io/yard-gfm/>.

## Development

```bash
bin/setup     # bundle install
just test     # rspec, with SimpleCov's 95% floor
just lint     # rubocop
just ci       # lint, test, and YARD's 100% documentation check
just doc      # the YARD site for this gem, built with this plugin
```

The specs run `yard doc` over a fixture project in a temporary directory, once per markdown provider, and assert on the generated HTML and the copied files. One more run starts a separate process with nothing but `--plugin gfm` in `.yardopts` to load the gem, the way a consumer loads it.

## License

MIT, see [LICENSE.txt](LICENSE.txt). The alert icons are [Primer Octicons](https://github.com/primer/octicons), also MIT.
