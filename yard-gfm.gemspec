# frozen_string_literal: true

require_relative "lib/yard/gfm/version"

Gem::Specification.new do |spec|
  spec.name = "yard-gfm"
  spec.version = YARD::GFM::VERSION
  spec.authors = ["Konstantin Gredeskoul"]
  spec.email = ["kigster@gmail.com"]

  spec.summary = "YARD plugin: render a GitHub README's alerts and images on a YARD site."
  spec.description = "Add `--plugin gfm` to .yardopts and a README written for GitHub renders on the YARD " \
                     "site the way it does on GitHub: `> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` " \
                     "and `[!CAUTION]` blockquotes become GitHub's styled alert boxes, whatever markdown " \
                     "provider YARD uses, and every image the README and the other extra files reference " \
                     "by a repository-relative path is copied into the output directory so it loads there."

  spec.homepage = "https://github.com/kigster/yard-gfm"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "https://github.com/kigster/yard-gfm/blob/main/CHANGELOG.md"
  spec.metadata["documentation_uri"] = "https://kigster.github.io/yard-gfm/"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb", "templates/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "yard", "~> 0.9"
end
