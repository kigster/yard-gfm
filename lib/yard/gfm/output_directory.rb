# frozen_string_literal: true

module YARD
  module GFM
    # Decides whether a YARD serializer writes into a real output directory,
    # the only place images may be copied to.
    #
    # It is an allowlist. `yard server` renders through
    # {YARD::Server::DocServerSerializer}, a FileSystemSerializer subclass
    # whose basepath is `""`; a copy through it would land at the filesystem
    # root (`/docs/img/a.png`). An unknown serializer may do anything, so only
    # the plain file serializer `yard doc` uses, with a basepath, qualifies.
    #
    # @example
    #   YARD::GFM::OutputDirectory.writable?(options.serializer)  # => true under `yard doc`
    module OutputDirectory
      # Serializer classes that write files under their basepath, matched
      # exactly: a subclass may write elsewhere, as DocServerSerializer does.
      SERIALIZERS = [YARD::Serializers::FileSystemSerializer].freeze

      # @param serializer [YARD::Serializers::Base, nil]
      # @return [Boolean] whether copies through it land in an output directory
      def self.writable?(serializer)
        SERIALIZERS.include?(serializer.class) && !serializer.basepath.to_s.strip.empty?
      end
    end
  end
end
