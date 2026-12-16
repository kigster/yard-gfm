# frozen_string_literal: true

require "uri"

module YARD
  module GFM
    # The value of one `<img src="…">`, split into the file path it names and
    # whatever follows that path. Only a relative path is local: an absolute
    # URL, a protocol-relative `//host/…`, a `data:` URI, a bare `#anchor` and
    # a site-absolute `/path` all stay exactly as written.
    #
    # @example
    #   source = YARD::GFM::ImageSource.new(raw: "docs/img/a%20b.png?raw=true")
    #   source.local?  # => true
    #   source.path    # => "docs/img/a b.png"
    #   source.suffix  # => "?raw=true"
    ImageSource = Data.define(:raw) do
      # @return [Boolean] whether the source names a file relative to the
      #   document that references it
      def local?
        return false if raw.empty? || raw.start_with?("#", "/", "\\")

        !raw.match?(ImageSource::SCHEME)
      end

      # @return [String] the path, percent-decoded, without query or fragment
      def path
        encoded = raw[ImageSource::PATH_PART].to_s
        URI.decode_uri_component(encoded)
      rescue ArgumentError
        encoded # a stray "%" that starts no escape is a literal character
      end

      # @return [String] the query and fragment, `""` when there are none
      def suffix = raw.delete_prefix(raw[ImageSource::PATH_PART].to_s)
    end

    # The patterns {ImageSource} matches with.
    class ImageSource
      # A URI scheme such as `https:`, `data:` or `mailto:` (RFC 3986, 3.1).
      SCHEME = /\A[a-z][a-z0-9+.-]*:/i

      # Everything before the first `?` or `#`.
      PATH_PART = /\A[^?#]*/
    end
  end
end
