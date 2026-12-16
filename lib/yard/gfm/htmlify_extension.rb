# frozen_string_literal: true

module YARD
  module GFM
    # Extends every HTML template object so that whatever `htmlify` renders,
    # the README, an extra file or a docstring, has its alerts rendered too.
    #
    # It goes in through {YARD::Templates::Template.extra_includes}, YARD's
    # documented way for a plugin to add helpers. Those are extended onto each
    # template after YARD's own helpers, so `super` here is
    # {YARD::Templates::Helpers::HtmlHelper#htmlify}.
    module HtmlifyExtension
      # Renders markup to HTML with YARD, then renders GitHub alerts in it.
      #
      # @param arguments [Array] the text and, optionally, its markup type,
      #   passed through to YARD's `htmlify`
      # @return [String] the HTML, with GitHub alert markup
      def htmlify(*arguments) = GFM.render_alerts(super)
    end
  end
end
