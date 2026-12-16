# frozen_string_literal: true

require "pathname"

module YARD
  module GFM
    # Resolves an image path, as written in a document, to a file inside the
    # project, and refuses anything that would publish a file it should not.
    #
    # A path is resolved the way GitHub resolves it: relative to the directory
    # of the document that references it. The result is the path relative to
    # the project root, which is also where the copy lands in the output
    # directory, so the output mirrors the repository's layout.
    #
    # Every check that decides what gets published runs on the symlink-free
    # target, because that is what a copy reads. A committed
    # `docs/img/logo.png -> ../../.env` has an image's name, but its target is
    # not an image, so it is refused.
    #
    # Nothing here raises: a path the filesystem rejects comes back as a
    # problem, like any other refusal.
    #
    # @example
    #   resolver = YARD::GFM::ProjectFile.new(root: "/src/acme")
    #   resolver.resolve("img/a.png", document: "docs/guide.md")
    #   # => #<data Resolution relative="docs/img/a.png", absolute="/src/acme/docs/img/a.png", problem=nil>
    class ProjectFile
      # File extensions an `<img>` can display. Anything else is refused, so a
      # stray `<img src=".env">` cannot publish a secret.
      IMAGE_EXTENSIONS = %w[.apng .avif .bmp .gif .ico .jpeg .jpg .png .svg .tif .tiff .webp].freeze

      # The largest file copied, in bytes. GitHub Pages refuses files over
      # 100 MB; anything near that in a README is a mistake worth a warning.
      MAX_BYTES = 50 * 1024 * 1024

      # The answer for one path: where the file is, or why it is not copied.
      #
      # `relative` is set whenever the path stays inside the project, even if
      # the file is then refused, so callers can still name it in a warning.
      # `absolute` is the target with every symlink resolved, set only when
      # the file may be copied.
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
        return refusal("its path contains a NUL byte") if path.include?("\0")

        absolute = File.expand_path(path, File.dirname(File.expand_path(document, root)))
        relative = relative_to_root(absolute)
        return refusal("it is outside the project root") unless relative

        inspect_target(relative, absolute)
      rescue ArgumentError, SystemCallError => e
        refusal("it cannot be resolved (#{e.message})")
      end

      private

      # @return [String] the project root, expanded
      attr_reader :root

      # @param problem [String]
      # @param relative [String, nil]
      # @return [Resolution] a refused path
      def refusal(problem, relative = nil) = Resolution.new(relative:, absolute: nil, problem:)

      # @param absolute [String]
      # @return [String, nil] the path below the root, nil when it is not below
      def relative_to_root(absolute)
        return unless absolute.start_with?(root + File::SEPARATOR)

        Pathname.new(absolute).relative_path_from(Pathname.new(root)).to_s
      end

      # Checks the file a path below the root leads to, symlinks followed.
      #
      # @param relative [String] the path below the root, as written
      # @param absolute [String] the same path, absolute, symlinks unresolved
      # @return [Resolution]
      def inspect_target(relative, absolute)
        return refusal("it is not an image", relative) unless image?(absolute)
        return refusal("it does not exist", relative) unless File.exist?(absolute)

        target = File.realpath(absolute)
        problem = problem_with(target)
        problem ? refusal(problem, relative) : Resolution.new(relative:, absolute: target, problem: nil)
      end

      # @param target [String] a path with every symlink resolved
      # @return [String, nil] why the target cannot be copied, nil when it can
      def problem_with(target)
        return "a symlink takes it outside the project root" unless target.start_with?(real_root + File::SEPARATOR)
        return "a symlink points it at something that is not an image" unless image?(target)
        return "it is not a regular file" unless File.file?(target)

        "it is larger than #{MAX_BYTES} bytes" if File.size(target) > MAX_BYTES
      end

      # @param path [String]
      # @return [Boolean] whether the name ends in an image extension
      def image?(path) = IMAGE_EXTENSIONS.include?(File.extname(path).downcase)

      # @return [String] the project root with every symlink resolved
      def real_root = (@real_root ||= File.realpath(root))
    end
  end
end
