# frozen_string_literal: true

require "yard"

require_relative "gfm/version"
require_relative "gfm/alert"
require_relative "gfm/alert_renderer"
require_relative "gfm/image_source"
require_relative "gfm/project_file"
require_relative "gfm/output_directory"
require_relative "gfm/image_publisher"
require_relative "gfm/htmlify_extension"

# YARD's own namespace. yard-gfm adds {YARD::GFM} to it, as YARD plugins do.
module YARD
  # A YARD plugin that renders a README written for GitHub the way GitHub
  # does. Load it with `--plugin gfm` in `.yardopts`.
  #
  # It does two things:
  #
  # - renders `> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]` and
  #   `[!CAUTION]` blockquotes as GitHub's alert boxes, and adds a stylesheet
  #   for them (see {render_alerts});
  # - copies every image that the README and the other extra files reference
  #   by a relative path into the output directory (see {publish_images}).
  #
  # This module is the gem's facade: the templates call these methods and
  # nothing behind them.
  module GFM
    # The template directory registered with YARD, holding the layout
    # overrides and the stylesheet.
    TEMPLATES_PATH = File.expand_path("../../templates", __dir__)

    # The stylesheet's path in the output directory.
    STYLESHEET = "css/yard-gfm.css"

    # Adds {HtmlifyExtension} to HTML templates, and to no other format.
    HTML_TEMPLATES_ONLY = proc { |options| HtmlifyExtension if options.format == :html }

    class << self
      # Renders GitHub alert blockquotes in rendered HTML.
      #
      # @example
      #   YARD::GFM.render_alerts("<blockquote><p>[!NOTE]\nRead me.</p></blockquote>")
      #
      # @param html [String, nil] HTML from any markup provider
      # @return [String, nil] the HTML with GitHub's alert markup
      def render_alerts(html) = AlertRenderer.new.call(html)

      # Copies the images a rendered document references into the output
      # directory, and rewrites the `src` of any that live below the
      # document's own directory.
      #
      # @param html [String] the rendered document
      # @param document [String] the document's path, as YARD knows it
      # @param serializer [YARD::Serializers::Base, nil] writes the output
      # @param copy [Boolean] false to rewrite only, without copying or warning
      # @param root [String] the project root; nothing outside it is copied
      # @return [String] the HTML
      def publish_images(html, document:, serializer:, copy: true, root: Dir.pwd)
        ImagePublisher.new(root:, serializer:).call(html, document:, copy:)
      end

      # @return [Array<String>] the stylesheets the layout adds to every page
      def stylesheets = [STYLESHEET]

      # Hooks the plugin into YARD. Requiring the gem calls it; calling it
      # again changes nothing.
      #
      # @return [void]
      def install!
        Templates::Engine.register_template_path(TEMPLATES_PATH)
        extra_includes = Templates::Template.extra_includes
        extra_includes << HTML_TEMPLATES_ONLY unless extra_includes.include?(HTML_TEMPLATES_ONLY)
      end
    end
  end
end

YARD::GFM.install!
