# frozen_string_literal: true

require "fileutils"

# Builds a small project in a temporary directory, with a README written for
# GitHub, an extra file in a subdirectory, a documented class, and the files
# that the image rules must and must not publish. Examples tagged
# `:fixture_project` get `project_dir`, `output_dir` and `run_yard`.
module FixtureProject
  # The bytes of every fixture image. Copies are compared against them.
  IMAGE_BYTES = "\x89PNG\r\n\x1A\nfixture image".b.freeze

  # The README every fixture project starts with.
  README = <<~MARKDOWN
    # Fixture

    > A plain quote stays a quote.

    > [!NOTE]
    > Useful information.

    > [!warning]
    >
    > Lowercase marker, body in its own paragraph.

    ![logo](docs/img/logo.png)

    <img src="demo/demo.gif" alt="demo">

    ![remote](https://example.com/remote.png)
    ![inline](data:image/png;base64,iVBORw0KGgo=)
    ![missing](docs/img/missing.png)
    ![escape](../outside.png)
    ![linked](docs/img/linked.png)
    ![secret](.env)
    ![leak](docs/img/leak.png)
    ![nul](docs/img/a%00.png)

    Two adjacent alerts follow.

    > [!NOTE]
    > First of two.

    > [!WARNING]
    > Second of two.

    Three adjacent alerts follow.

    > [!TIP]
    > First of three.

    > [!IMPORTANT]
    > Second of three.

    > [!CAUTION]
    > Third of three.

    See [the guide](docs/guide.md).
  MARKDOWN

  # The images the README refers to that must not be copied, as written.
  REFUSED_IMAGES = %w[docs/img/missing.png ../outside.png docs/img/linked.png .env docs/img/leak.png
                      docs/img/a%00.png].freeze

  # The alert kinds the README renders, in order.
  README_ALERTS = %w[note warning note warning tip important caution].freeze

  # An extra file one directory down, whose image path is relative to it.
  GUIDE = <<~MARKDOWN
    # Guide

    > [!TIP]
    > Images resolve against this file's directory.

    ![chart](img/chart.png)
  MARKDOWN

  # A documented class whose docstring carries an alert.
  SOURCE = <<~RUBY
    # A widget.
    #
    # > [!CAUTION]
    # > Handle with care.
    class Widget
    end
  RUBY

  # @return [String] the fixture project's root
  def project_dir
    @project_dir ||= File.join(sandbox, "project")
  end

  # @return [String] where `yard doc` writes the site
  def output_dir = File.join(project_dir, "doc")

  # Writes the fixture project, and returns its root.
  #
  # @param yardopts [Array<String>] the lines of the project's .yardopts
  # @return [String]
  def build_project(yardopts: default_yardopts)
    write("README.md", README)
    write("docs/guide.md", GUIDE)
    write("lib/widget.rb", SOURCE)
    write(".yardopts", "#{yardopts.join("\n")}\n")
    write(".env", "SECRET=not-for-publishing\n")
    write_images
    project_dir
  end

  # @return [Array<String>] the .yardopts lines the fixture project uses
  def default_yardopts
    ["--plugin gfm", "--markup markdown", "--readme README.md", "--output-dir doc", "lib/**/*.rb", "-",
     "docs/guide.md"]
  end

  # Runs `yard doc` in this process, inside the fixture project.
  #
  # @param arguments [Array<String>] extra command-line arguments
  # @return [String] everything YARD logged
  def run_yard(*arguments)
    capturing_log do
      Dir.chdir(project_dir) do
        YARD::Registry.clear
        YARD::Templates::Helpers::MarkupHelper.clear_markup_cache
        YARD::CLI::Yardoc.run("--no-save", "--no-stats", *arguments)
      end
    end
  end

  # @param path [String] a path below the output directory
  # @return [String] the generated file's contents
  def generated(path) = File.read(File.join(output_dir, path))

  private

  # Writes the images, one outside the project, and two symlinks that must
  # not publish what they point at.
  #
  # @return [void]
  def write_images
    %w[docs/img/logo.png demo/demo.gif docs/img/chart.png].each { |image| write(image, IMAGE_BYTES) }
    File.binwrite(File.join(sandbox, "outside.png"), IMAGE_BYTES)
    File.symlink(File.join(sandbox, "outside.png"), File.join(project_dir, "docs/img/linked.png"))
    File.symlink("../../.env", File.join(project_dir, "docs/img/leak.png"))
  end

  # @return [String] a temporary directory, removed after the example
  def sandbox
    @sandbox ||= Dir.mktmpdir("yard-gfm").tap { |dir| sandboxes << dir }
  end

  # @return [Array<String>]
  def sandboxes = (@sandboxes ||= [])

  # @param path [String] relative to the project root
  # @param contents [String]
  # @return [void]
  def write(path, contents)
    full = File.join(project_dir, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.binwrite(full, contents)
  end

  RSpec.configure do |config|
    config.after(:each, :fixture_project) do
      sandboxes.each { |dir| FileUtils.rm_rf(dir) }
    end
  end
end
