# frozen_string_literal: true

# Drives `yard server`'s request handling in this process: YARD's router, its
# commands and its DocServerSerializer, without forking or opening a socket.
# Examples tagged `:fixture_project` get `serve`.
module YardServer
  # Serves one path the way `yard server` does, through YARD's router and
  # its DocServerSerializer, without forking or opening a socket.
  #
  # @param path [String] the request path, e.g. "/docs/file/README.md"
  # @return [Array(Integer, Hash, Array<String>)] the Rack-style response
  def serve(path)
    response = nil
    templates_before = YARD::Templates::Engine.constants
    capturing_log do
      Dir.chdir(project_dir) do
        YARD::Registry.clear
        YARD::CLI::Yardoc.run("-n", "--no-stats")
        library = YARD::Server::LibraryVersion.new("fixture", nil, File.join(project_dir, ".yardoc"))
        adapter = YARD::Server::Adapter.new({ "fixture" => [library] }, single_library: true, use_fork: false)
        response = adapter.router.call(ServerRequest.new(path_info: path, path:))
      end
    end
    response
  ensure
    # Adapter.new adds the server's helper and templates globally; take them
    # back out, or every later `yard doc` renders as if it were the server.
    YARD::Server::Adapter.shutdown
    # YARD caches each template module under a name made from its first
    # path. One built while the server's templates were registered keeps the
    # server's path list, and a later `yard doc` in this process would reuse
    # it and write nothing. Separate processes never share the cache.
    (YARD::Templates::Engine.constants - templates_before.to_a).each do |name|
      YARD::Templates::Engine.send(:remove_const, name) # rubocop:disable RSpec/RemoveConst
    end
  end

  # The parts of a Rack request YARD's server commands read.
  ServerRequest = Struct.new(:path_info, :path, :query, :query_string, :script_name, :version_supplied,
                             keyword_init: true) do
    # @return [Hash] no query parameters
    def query = self[:query] || {}

    # @return [String] no query string
    def query_string = self[:query_string] || ""

    # @return [String] mounted at the root
    def script_name = self[:script_name] || ""

    # @return [Boolean] never an XHR request
    def xhr? = false
  end
end

RSpec.configure do |config|
  config.include YardServer, :fixture_project
end
