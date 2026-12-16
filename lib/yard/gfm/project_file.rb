# frozen_string_literal: true

require "pathname"

module YARD
  module GFM
    # Resolves an image path, as written in a document, to a file inside the
    # project, and refuses anything that would publish a file from outside it.
    #
    # A path is resolved the way GitHub resolves it: relative to the directory
    # of the document that references it. The result is the path relative to
    # the project root, which is also where the copy lands in the output
    # directory, so the output mirrors the repository's layout.
    #
    # @example
    #   resolver = YARD::GFM::ProjectFile.new(root: "/src/acme")
    #   resolver.resolve("img/a.png", document: "docs/guide.md")
    #   # => #<data Resolution relative="docs/img/a.png", absolute="/src/acme/docs/img/a.png", problem=nil>
    class ProjectFile
      # File extensions an `<img>` can display. Anything else is refused, so a
      # stray `<img src=".env">` cannot publish a secret.
      IMAGE_EXTENSIONS = %w[.apng .avif .bmp .gif .ico .jpeg .jpg .png .svg .tif .tiff .webp].freeze

      # The answer for one path: where the file is, or why it is not copied.
      #
      # `relative` is set whenever the path stays inside the project, even if
      # the file is then refused, so callers can still name it in a warning.
      Resolution = Data.define(:relative, :absolute, :problem) do
        # @return [Boolean] whether the file may be copied
        def ok? = problem.nil?
      end

      # @param root [String] the project root; nothing outside it is copied
      def initialize(root:)
        @root = File.expand_path(root)
      end

      # Resolves a path written in a document.
      #
      # @param path [String] the decoded path, without query or fragment
      # @param document [String] the referencing document's path, absolute or
      #   relative to the root
      # @return [Resolution] `problem` is nil, or a short reason the file is
      #   not copied
      def resolve(path, document:)
        absolute = File.expand_path(path, File.dirname(File.expand_path(document, root)))
        relative = relative_to_root(absolute)
        return Resolution.new(relative: nil, absolute:, problem: "it is outside the project root") unless relative

        Resolution.new(relative:, absolute:, problem: problem_with(absolute))
      end

      private

      # @return [String] the project root, expanded
      attr_reader :root

      # @param absolute [String]
      # @return [String, nil] the path below the root, nil when it is not below
      def relative_to_root(absolute)
        return unless absolute.start_with?(root + File::SEPARATOR)

        Pathname.new(absolute).relative_path_from(Pathname.new(root)).to_s
      end

      # @param absolute [String] a path below the root
      # @return [String, nil] why the file cannot be copied, nil when it can
      def problem_with(absolute)
        return "it is not an image" unless IMAGE_EXTENSIONS.include?(File.extname(absolute).downcase)
        return "it does not exist" unless File.exist?(absolute)
        return "a symlink takes it outside the project root" unless inside_real_root?(File.realpath(absolute))

        "it is not a regular file" unless File.file?(absolute)
      end

      # @param real [String] a path with every symlink resolved
      # @return [Boolean]
      def inside_real_root?(real)
        real.start_with?(File.realpath(root) + File::SEPARATOR)
      end
    end
  end
end
