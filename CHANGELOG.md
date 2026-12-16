# Changelog

All notable changes to this project are documented in this file. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-16

### Added

- `--plugin gfm` loads the plugin from `.yardopts` or the command line.
- GitHub alerts: `> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` and `[!CAUTION]` blockquotes render as GitHub's alert markup, with Octicons, in the README, the other extra files and docstrings, behind any markdown provider.
- `css/yard-gfm.css`, linked from every page, styles the five alert kinds for YARD's default theme.
- README images: every image the README and the other extra files reference by a relative path is copied into the output directory under its path from the project root. Paths outside the root, symlinks that point out or at a non-image, non-image files, files over 50 MB and paths with a NUL byte are refused with a warning. Under `yard server` nothing is copied.

[0.1.0]: https://github.com/kigster/yard-gfm/releases/tag/v0.1.0
[unreleased]: https://github.com/kigster/yard-gfm/compare/v0.1.0...HEAD
