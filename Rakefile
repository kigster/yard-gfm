# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "yard"
require "fileutils"
require "pathname"

def shell(*args)
  puts "running: #{args.join(" ")}"
  system(args.join(" "))
end

desc "Clean all temporary files"
task :clean do
  shell("rm -rf pkg/ tmp/ coverage/ doc/ .yardoc/")
end

desc "Build the gem locally into pkg/ and install it"
task gem: [:build] do
  shell("gem install pkg/*")
end

desc "Make the files the gem ships readable by everyone"
task :permissions do
  # `gem build` packs each file with its mode on disk, so under a umask such
  # as 027 the gem would install files only their owner can read. Only the
  # gemspec's own files are touched: a blanket chmod would also open up
  # .env and friends.
  files = Gem::Specification.load(File.expand_path("yard-gfm.gemspec", __dir__)).files
  directories = files.flat_map { |file| Pathname(file).dirname.descend.map(&:to_s) }.uniq - ["."]
  FileUtils.chmod("go+rx", directories)
  FileUtils.chmod("go+r", files)
end

# bundler's `rake build` runs this first.
task build: %i[clean permissions]

# Files, title, markup and `--plugin gfm` come from .yardopts, so `yard doc`
# and this task build the same site: the gem documents itself with itself.
YARD::Rake::YardocTask.new(:yard)

desc "Generate the YARD documentation into doc/ and open doc/index.html"
task doc: :yard do
  index = File.expand_path("doc/index.html", __dir__)
  opener = RUBY_PLATFORM.include?("darwin") ? "open" : "xdg-open"

  # An open that fails, on a headless box or in CI, is not a failed build.
  system(opener, index) || warn("Documentation written to #{index}")
end

RSpec::Core::RakeTask.new(:spec)

task default: :spec
