# Decisions on yard-gfm

## Identity

- The gem is `yard-gfm`, MIT, at <https://github.com/kigster/yard-gfm>. YARD's `Config.load_plugin` prefixes a plugin name with `yard-` and requires it, so consumers write `--plugin gfm` and YARD runs `require "yard-gfm"`.
- The code lives in `YARD::GFM`, the namespace YARD plugins use. `lib/yard-gfm.rb` only requires `lib/yard/gfm.rb`.
- Ruby `>= 3.2` (the first with `Data.define`), `yard ~> 0.9`. CI runs Ruby 3.2, 3.3, 3.4 and 4.0.

## Scope

- Exactly two jobs: render GitHub alerts, and copy the images the README and the other extra files reference.
- Relative links between files (`[x](CHANGELOG.md)`) are out of scope; the README points at `yard-relative_markdown_links`.
- No dark mode, no `<picture>`/`srcset`, no images from docstrings.

## Alerts

- They are rendered from the HTML a markup provider produced, not from markdown, so every provider gives the same result. The specs cover YARD's built-in provider, redcarpet and kramdown.
- The hook is `YARD::Templates::Template.extra_includes`, YARD's documented way to add helpers: a module whose `htmlify` calls `super` and then renders alerts, added to HTML templates only. It covers the README, the extra files and docstrings.
- The output is GitHub's markup, class names and Octicons included, so the stylesheet also fits alerts a provider renders natively.
- The rules follow GitHub: case-insensitive marker, which must end its line; nested blockquotes are never alerts.
- A marker paragraph anywhere at a blockquote's top level starts an alert, because redcarpet merges blockquotes separated by a blank line.
- No HTML parser dependency: markup providers emit regular HTML, and a tag scanner that tracks blockquote depth is enough. Nokogiri would be a native dependency for every consumer.
- The scan is linear: one StringScanner pass per pattern, byte offsets throughout, and the nesting depth carried forward between markers. `Regexp#match(string, position)` and character offsets cost time proportional to the position, which made the first version quadratic.

## Stylesheet

- The plugin registers its `templates/` directory with `Engine.register_template_path`. `default/layout/html/setup.rb` appends `css/yard-gfm.css` to `stylesheets`; YARD's fulldoc writes it from `default/fulldoc/html/css/yard-gfm.css`.
- Colors are GitHub's light theme, which matches YARD's default theme.

## Images

- `default/layout/html/setup.rb` wraps `diskfile`, the method that renders an extra file, and hands the HTML to `YARD::GFM.publish_images`.
- Only `<img src>` in rendered HTML is read, so code blocks never yield false matches and any provider works.
- Paths resolve like GitHub's: relative to the referencing file. The copy goes to the path relative to the project root; the `src` is rewritten when that differs from what the file wrote.
- The README is rendered twice (`index.html`, `file.README.html`); only the second copies and warns, so each image is copied once and each warning printed once.
- Absolute URLs, `//host` URLs, `data:` URIs, anchors and `/paths` are skipped.
- Missing files warn and never fail the build.
- Nothing outside the project root is copied: `..` escapes and symlinks pointing out are refused, and only image extensions are copied, so `<img src=".env">` cannot publish a secret.
- Every check that decides what is published (inside the root, image extension, regular file, size) runs on the symlink-free target, the file a copy reads. `logo.png -> ../../.env` is refused.
- Files over 50 MB are refused: GitHub Pages rejects files over 100 MB, and an image that size in a README is a mistake.
- A path with a NUL byte, and any `ArgumentError` or `SystemCallError` while resolving, reading or writing, becomes a warning. Nothing in the image path raises.
- Copies go through YARD's serializer, so they land wherever `--output-dir` points.
- Copies happen only through an allowlisted serializer: exactly `YARD::Serializers::FileSystemSerializer`, with a non-blank basepath. `yard server`'s `DocServerSerializer` has basepath `""` and would write at the filesystem root, so under the server nothing is copied and nothing is warned about.

## Project

- RSpec with SimpleCov at 95% or more; integration specs run `yard doc` over a fixture project in a temporary directory.
- RuboCop with zero offenses; YARD documentation at 100%.
- Pull requests build the gem's own YARD site with `--fail-on-warning`, so a broken template fails before the merge.
- `just publish` runs `rake permissions` first: `gem build` keeps on-disk modes, and under umask 027 the files would ship unreadable to other users. The task touches only the gemspec's files.
- The gem documents itself with itself: its `.yardopts` has `--plugin gfm`, and the Docs workflow publishes the site to GitHub Pages.
