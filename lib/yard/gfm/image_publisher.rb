# frozen_string_literal: true

require "uri"
if RUBY_VERSION < "3.5"
  require "cgi/util"
else
  require "cgi/escape"
end

module YARD
  module GFM
    # Copies the images a rendered document points at into YARD's output
    # directory, under their path relative to the project root, so a README
    # that shows `docs/img/a.png` on GitHub shows it on the YARD site too.
    #
    # Extra files are rendered as `file.NAME.html` at the top of the output
    # directory, so an image path resolves there exactly when it is relative to
    # the project root. A document in a subdirectory that writes `img/a.png`
    # (meaning `docs/img/a.png`) gets its `src` rewritten to the root-relative
    # path; a document at the root keeps its HTML untouched.
    #
    # A path it cannot honour (missing, not an image, outside the root) earns
    # a warning and stays as written. Nothing here raises: a broken image is
    # never worth a failed documentation build.
    #
    # It copies only through a serializer that writes into an output directory
    # (see {OutputDirectory}). Under `yard server` there is none, so it
    # neither copies nor warns.
    #
    # @example
    #   publisher = YARD::GFM::ImagePublisher.new(root: Dir.pwd, serializer: options.serializer)
    #   html = publisher.call(html, document: "README.md")
    class ImagePublisher
      # One `<img …>` tag.
      IMG_TAG = /<img\b[^>]*>/i

      # Its `src` attribute, double-quoted, single-quoted or bare. The
      # lookbehind keeps `data-src` and friends out.
      SRC_ATTRIBUTE = /(?<![\w-])(?<name>src\s*=\s*)(?:"(?<value>[^"]*)"|'(?<value>[^']*)'|(?<value>[^\s"'>]+))/i

      # @param root [String] the project root; images are copied from below it
      # @param serializer [YARD::Serializers::Base, nil] writes into the output
      #   directory; with none that {OutputDirectory.writable?}, nothing is
      #   copied and nothing is warned about
      # @param logger [#warn] where warnings go
      def initialize(root:, serializer:, logger: YARD::Logger.instance)
        @project = ProjectFile.new(root:)
        @serializer = serializer if OutputDirectory.writable?(serializer)
        @logger = logger
      end

      # Copies every local image the HTML references, and rewrites the `src` of
      # any whose root-relative path differs from what the document wrote.
      #
      # @param html [String] the rendered document
      # @param document [String] the document's path, absolute or relative to
      #   the root
      # @param copy [Boolean] false to rewrite only. YARD renders the README
      #   twice (index.html and file.README.html); the second rendering passes
      #   false so each image is copied, and each warning printed, once.
      # @return [String] the HTML, with rewritten `src` attributes
      def call(html, document:, copy: true)
        return html unless html.is_a?(String)

        copy &&= !serializer.nil?
        html.gsub(IMG_TAG) { |tag| publish_tag(tag, document:, copy:) }
      end

      private

      # @return [ProjectFile] resolves paths inside the project root
      attr_reader :project

      # @return [YARD::Serializers::FileSystemSerializer, nil] writes into the
      #   output directory; nil when there is none to write to
      attr_reader :serializer

      # @return [#warn] where warnings go
      attr_reader :logger

      # @param tag [String] one `<img …>` tag
      # @param document [String]
      # @param copy [Boolean]
      # @return [String] the tag, its `src` rewritten when needed
      def publish_tag(tag, document:, copy:)
        attribute = SRC_ATTRIBUTE.match(tag)
        return tag unless attribute

        source = ImageSource.new(raw: CGI.unescapeHTML(attribute[:value]))
        return tag unless source.local?

        resolution = project.resolve(source.path, document:)
        if resolution.ok?
          copy_file(document, source, resolution) if copy
          rewrite(tag, attribute, source, resolution)
        else
          warn_about(document, source, resolution.problem) if copy
          tag
        end
      end

      # @param document [String]
      # @param source [ImageSource]
      # @param resolution [ProjectFile::Resolution] a file that may be copied
      # @return [void]
      def copy_file(document, source, resolution)
        serializer.serialize(resolution.relative, File.binread(resolution.absolute))
      rescue SystemCallError, IOError => e
        warn_about(document, source, "it cannot be copied (#{e.message})")
      end

      # @param tag [String]
      # @param attribute [MatchData] the tag's `src` attribute
      # @param source [ImageSource]
      # @param resolution [ProjectFile::Resolution]
      # @return [String]
      def rewrite(tag, attribute, source, resolution)
        return tag if resolution.relative == source.path

        url = resolution.relative.split("/").map { |segment| URI.encode_uri_component(segment) }.join("/")
        value = CGI.escapeHTML(url + source.suffix)
        tag[0...attribute.begin(0)] + %(#{attribute[:name]}"#{value}") + tag[attribute.end(0)..]
      end

      # @param document [String]
      # @param source [ImageSource]
      # @param problem [String] why the image is not copied
      # @return [void]
      def warn_about(document, source, problem)
        logger.warn("yard-gfm: #{document} shows the image #{source.raw}, which is not copied because #{problem}")
      end
    end
  end
end
