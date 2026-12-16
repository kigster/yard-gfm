# frozen_string_literal: true

require "strscan"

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
    # The work is linear in the size of the HTML. Every scan runs once, on a
    # StringScanner, and offsets are bytes: `Regexp#match(string, position)`
    # and character offsets both cost time proportional to the position, which
    # made an earlier version quadratic.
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

      # How many bytes before a marker {BLOCK_END} can start: `</blockquote>`
      # is the longest, with room for `<hr />` spelled with extra spaces.
      LONGEST_BLOCK_END = 24

      # The bytes HTML treats as whitespace between tags.
      WHITESPACE_BYTES = [0x20, 0x09, 0x0A, 0x0D, 0x0C].freeze

      # What is left of the marker's paragraph when the marker had it alone.
      EMPTY_PARAGRAPH_END = %r{\A\s*</p>}

      # One blockquote tag, by byte offset.
      Tag = Data.define(:start, :finish, :text) do
        # @return [Boolean] whether this is `</blockquote>`
        def closing? = text.start_with?("</")
      end

      # One marker paragraph's opening, by byte offset.
      Marker = Data.define(:start, :finish, :kind, :paragraph_attributes)

      # A top-level blockquote: byte offsets of the whole element and of its
      # content.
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
          replacement = render(bytes(html, blockquote.content_start, blockquote.content_end), blockquote.opening_tag)
          next unless replacement

          output << bytes(html, cursor, blockquote.start) << replacement
          cursor = blockquote.finish
        end

        output << bytes(html, cursor, html.bytesize)
      end

      private

      # @param string [String]
      # @param from [Integer] byte offset
      # @param to [Integer] byte offset, exclusive
      # @return [String]
      def bytes(string, from, to) = string.byteslice(from, to - from)

      # Walks the blockquote tags in order, keeping the nesting depth.
      #
      # @param html [String]
      # @return [Array<Blockquote>] every top-level blockquote that closes
      def top_level_blockquotes(html)
        found = []
        depth = 0
        opening = nil

        tags(html).each do |tag|
          if !tag.closing?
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
      # @return [Array<Tag>] every blockquote tag, in order
      def tags(html)
        matches(html, BLOCKQUOTE_TAG) { |scanner, start| Tag.new(start:, finish: scanner.pos, text: scanner.matched) }
      end

      # Scans once for every match of a pattern.
      #
      # @param string [String]
      # @param pattern [Regexp]
      # @yieldparam scanner [StringScanner] positioned after the match
      # @yieldparam start [Integer] the match's first byte
      # @yieldreturn [Object] what to collect for the match
      # @return [Array<Object>]
      def matches(string, pattern)
        scanner = StringScanner.new(string)
        found = []
        found << yield(scanner, scanner.pos - scanner.matched.bytesize) while scanner.scan_until(pattern)
        found
      end

      # @param opening [Tag] the blockquote's opening tag
      # @param closing [Tag] its matching closing tag
      # @return [Blockquote]
      def blockquote_between(opening, closing)
        Blockquote.new(
          opening_tag: opening.text, start: opening.start, content_start: opening.finish,
          content_end: closing.start, finish: closing.finish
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

        lead = bytes(content, 0, markers.first.start)
        parts = lead.strip.empty? ? [] : ["#{opening_tag}#{lead.rstrip}\n</blockquote>"]
        markers.each_with_index do |marker, index|
          stop = markers[index + 1]&.start || content.bytesize
          parts << alert(marker, bytes(content, marker.finish, stop))
        end

        parts.join("\n")
      end

      # Finds the marker paragraphs at the blockquote's top level. The nesting
      # depth is carried forward from marker to marker through the list of
      # tags, never recounted from the start.
      #
      # @param content [String] a blockquote's inner HTML
      # @return [Array<Marker>] its top-level marker paragraphs, in order
      def top_level_markers(content)
        nested = tags(content)
        next_tag = 0
        depth = 0

        candidates(content).select do |marker|
          while next_tag < nested.size && nested[next_tag].finish <= marker.start
            depth += nested[next_tag].closing? ? -1 : 1
            next_tag += 1
          end
          depth.zero? && after_block_end?(content, marker.start)
        end
      end

      # @param content [String]
      # @return [Array<Marker>] every marker paragraph, nested or not
      def candidates(content)
        matches(content, MARKER_PARAGRAPH) do |scanner, start|
          Marker.new(start:, finish: scanner.pos, kind: scanner[:marker],
                     paragraph_attributes: scanner[:paragraph_attributes])
        end
      end

      # @param content [String]
      # @param offset [Integer] the byte where a marker paragraph starts
      # @return [Boolean] whether only whitespace separates it from the start
      #   of the content or from the end of a block-level element
      def after_block_end?(content, offset)
        last = offset - 1
        last -= 1 while last >= 0 && WHITESPACE_BYTES.include?(content.getbyte(last))
        return true if last.negative?

        from = [last - LONGEST_BLOCK_END + 1, 0].max
        bytes(content, from, last + 1).scrub.match?(BLOCK_END)
      end

      # @param marker [Marker] the marker paragraph's opening
      # @param rest [String] everything from the marker to the alert's end
      # @return [String] the alert
      def alert(marker, rest)
        body =
          if rest.match?(EMPTY_PARAGRAPH_END)
            rest.sub(EMPTY_PARAGRAPH_END, "")
          else
            "<p#{marker.paragraph_attributes}>#{rest.lstrip}"
          end

        Alert.for(marker.kind).wrap(body.strip)
      end
    end
  end
end
