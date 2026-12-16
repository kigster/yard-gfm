# frozen_string_literal: true

module YARD
  module GFM
    # Turns GitHub alert blockquotes in rendered HTML into GitHub's alert
    # markup. It reads HTML rather than markdown, so it works the same behind
    # every markdown provider YARD supports: each of them renders
    #
    #   > [!NOTE]
    #   > Useful information.
    #
    # as a `<blockquote>` holding a paragraph that starts with `[!NOTE]`.
    #
    # The rules:
    #
    # - the marker is case-insensitive, and must end its line, as on GitHub:
    #   `> [!NOTE] text` on one line stays an ordinary blockquote;
    # - the body may share the marker's paragraph or start a new one;
    # - only blockquotes that are not inside another blockquote are read, and
    #   one without a marker is left exactly as it was;
    # - a marker paragraph anywhere at the top level of a blockquote starts an
    #   alert, not just the first one. Redcarpet merges blockquotes separated
    #   by a blank line into one, so `> text`, a blank line, then `> [!NOTE]`
    #   reaches this class as one blockquote. Splitting it at each marker
    #   restores what GitHub shows: the quote, then the alert.
    #
    # @example
    #   YARD::GFM::AlertRenderer.new.call("<blockquote>\n<p>[!TIP]\nUse it.</p>\n</blockquote>")
    #   # => "<div class=\"markdown-alert markdown-alert-tip\">…<p>Use it.</p>\n</div>"
    class AlertRenderer
      # An opening or closing blockquote tag.
      BLOCKQUOTE_TAG = %r{<(/?)blockquote(?:\s[^>]*)?>}i

      # A paragraph that opens with a known marker ending its line.
      MARKER_PARAGRAPH = %r{
        <p(?<paragraph_attributes>\s[^>]*)?>\s*
        \[!(?<marker>note|tip|important|warning|caution)\]
        [ \t]*(?:<br\s*/?>)?[ \t]*(?:\r?\n|(?=</p>))
      }ix

      # The end of a block-level element. A marker paragraph must follow one,
      # or open the blockquote, to sit at the blockquote's top level rather
      # than inside a list item or a table cell.
      BLOCK_END = %r{(?:</(?:p|ul|ol|dl|pre|div|table|blockquote|h[1-6])>|<hr\s*/?>)\z}i

      # What is left of the marker's paragraph when the marker had it alone.
      EMPTY_PARAGRAPH_END = %r{\A\s*</p>}

      # A top-level blockquote: offsets of the whole element and of its content.
      Blockquote = Data.define(:opening_tag, :start, :content_start, :content_end, :finish)

      # Renders every alert in the HTML.
      #
      # @param html [String, nil] HTML produced by a markup provider
      # @return [String, nil] the same HTML with each alert blockquote replaced;
      #   anything that is not a String comes back unchanged
      def call(html)
        return html unless html.is_a?(String) && html.include?("[!")

        output = +""
        cursor = 0
        top_level_blockquotes(html).each do |blockquote|
          replacement = render(html[blockquote.content_start...blockquote.content_end], blockquote.opening_tag)
          next unless replacement

          output << html[cursor...blockquote.start] << replacement
          cursor = blockquote.finish
        end

        output << html[cursor..]
      end

      private

      # Walks the blockquote tags in order, keeping the nesting depth.
      #
      # @param html [String]
      # @return [Array<Blockquote>] every top-level blockquote that closes
      def top_level_blockquotes(html)
        found = []
        depth = 0
        opening = nil

        each_tag(html) do |tag|
          if tag[1].empty?
            opening = tag if depth.zero?
            depth += 1
          elsif depth.positive?
            depth -= 1
            found << blockquote_between(opening, tag) if depth.zero?
          end
        end

        found
      end

      # @param html [String]
      # @yieldparam tag [MatchData] one blockquote tag
      # @return [void]
      def each_tag(html)
        position = 0
        while (tag = BLOCKQUOTE_TAG.match(html, position))
          yield tag
          position = tag.end(0)
        end
      end

      # @param opening [MatchData] the blockquote's opening tag
      # @param closing [MatchData] its matching closing tag
      # @return [Blockquote]
      def blockquote_between(opening, closing)
        Blockquote.new(
          opening_tag: opening[0], start: opening.begin(0), content_start: opening.end(0),
          content_end: closing.begin(0), finish: closing.end(0)
        )
      end

      # Renders one blockquote's content: any text before the first marker
      # stays a blockquote, and each marker starts an alert that runs to the
      # next marker or the end.
      #
      # @param content [String] the blockquote's inner HTML
      # @param opening_tag [String] the blockquote's own opening tag
      # @return [String, nil] the replacement, nil when there is no marker
      def render(content, opening_tag)
        markers = top_level_markers(content)
        return if markers.empty?

        lead = content[0...markers.first.begin(0)]
        parts = lead.strip.empty? ? [] : ["#{opening_tag}#{lead.rstrip}\n</blockquote>"]
        markers.each_with_index do |marker, index|
          stop = markers[index + 1]&.begin(0) || content.length
          parts << alert(marker, content[marker.end(0)...stop])
        end

        parts.join("\n")
      end

      # @param content [String] a blockquote's inner HTML
      # @return [Array<MatchData>] its marker paragraphs, in order
      def top_level_markers(content)
        markers = []
        position = 0
        while (marker = MARKER_PARAGRAPH.match(content, position))
          markers << marker if top_level?(content[0...marker.begin(0)])
          position = marker.end(0)
        end
        markers
      end

      # @param before [String] the content in front of a marker paragraph
      # @return [Boolean] whether the paragraph is a direct child of the
      #   blockquote: outside any nested blockquote, after a block's end
      def top_level?(before)
        depth = before.scan(BLOCKQUOTE_TAG).sum { |(closing)| closing.empty? ? 1 : -1 }
        return false unless depth.zero?

        trimmed = before.rstrip
        trimmed.empty? || trimmed.match?(BLOCK_END)
      end

      # @param marker [MatchData] the marker paragraph's opening
      # @param rest [String] everything from the marker to the alert's end
      # @return [String] the alert
      def alert(marker, rest)
        body =
          if rest.match?(EMPTY_PARAGRAPH_END)
            rest.sub(EMPTY_PARAGRAPH_END, "")
          else
            "<p#{marker[:paragraph_attributes]}>#{rest.lstrip}"
          end

        Alert.for(marker[:marker]).wrap(body.strip)
      end
    end
  end
end
