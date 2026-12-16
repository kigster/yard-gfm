# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "yard doc with --plugin gfm", :fixture_project do
  before { build_project }

  {
    "yard" => "YARD's own hybrid markdown",
    "redcarpet" => "redcarpet",
    "kramdown" => "kramdown"
  }.each do |provider, name|
    context "when #{name} renders the markdown" do
      before { @log = run_yard("--markup-provider", provider) }

      let(:log) { @log } # rubocop:disable RSpec/InstanceVariable
      let(:readme) { generated("file.README.html") }

      it "renders the README's alerts and leaves the plain quote alone" do
        expect(readme.scan(/markdown-alert markdown-alert-(\w+)"/).flatten).to eq(FixtureProject::README_ALERTS)
        expect(readme).to include("Lowercase marker, body in its own paragraph.")
        expect(readme).to match(%r{<blockquote>\s*<p>A plain quote stays a quote.</p>\s*</blockquote>})
        expect(readme).not_to include("[!NOTE]")
      end

      it "renders the same alerts on index.html" do
        expect(generated("index.html").scan(/markdown-alert markdown-alert-(\w+)"/).flatten)
          .to eq(FixtureProject::README_ALERTS)
      end

      it "puts each of two and three adjacent alerts in its own box" do
        { "Note" => "First of two.", "Warning" => "Second of two.", "Tip" => "First of three.",
          "Important" => "Second of three.", "Caution" => "Third of three." }.each do |title, body|
          expect(readme).to match(%r{#{title}</p>\s*<p>#{Regexp.escape(body)}</p>\s*</div>})
        end
      end

      it "leaves no literal marker on any page" do
        Dir[File.join(output_dir, "**/*.html")].each do |page|
          expect(File.read(page)).not_to match(/<p>\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]/i), page
        end
      end

      it "renders alerts in extra files and docstrings" do
        expect(generated("file.guide.html")).to include('class="markdown-alert markdown-alert-tip"')
        expect(generated("Widget.html")).to include('class="markdown-alert markdown-alert-caution"')
      end

      it "links and writes the stylesheet" do
        expect(generated("index.html")).to include('href="css/yard-gfm.css"')
        expect(generated("Widget.html")).to include('href="css/yard-gfm.css"')
        expect(generated("css/yard-gfm.css")).to include(".markdown-alert-caution")
      end

      it "copies the images the README and the guide show" do
        %w[docs/img/logo.png demo/demo.gif docs/img/chart.png].each do |image|
          expect(File.binread(File.join(output_dir, image))).to eq(FixtureProject::IMAGE_BYTES)
        end
        expect(readme).to include('src="docs/img/logo.png"', 'src="demo/demo.gif"')
      end

      it "points the guide's image at the copy" do
        expect(generated("file.guide.html")).to include('src="docs/img/chart.png"')
      end

      it "publishes nothing from outside the project, and no secrets" do
        [File.join(output_dir, "docs/img/linked.png"), File.join(project_dir, "outside.png"),
         File.join(output_dir, ".env"), File.join(output_dir, "docs/img/missing.png"),
         File.join(output_dir, "docs/img/leak.png")].each do |path|
          expect(File).not_to exist(path)
        end
      end

      it "warns once about each image it does not copy" do
        FixtureProject::REFUSED_IMAGES.each do |image|
          expect(log.scan("the image #{image}, which").size).to eq(1)
        end
      end
    end
  end

  context "when `yard server` renders the README" do
    subject(:response) { serve("/docs/file/README.md") }

    it "renders the page, with its alerts" do
      expect(response.first).to eq(200)
      expect(response.last.join).to include('class="markdown-alert markdown-alert-note"')
    end

    it "copies nothing, because the server has no output directory" do
      response
      expect(File).not_to exist(output_dir)
      expect(File).not_to exist("/docs/img/logo.png")
    end
  end

  context "when `--plugin gfm` in .yardopts loads the gem in a new process" do
    let(:lib) { File.expand_path("../../lib", __dir__) }
    let(:yard) { Gem.bin_path("yard", "yard") }
    # Only RUBYLIB puts the gem on the load path, and nothing requires it, so
    # the plugin loads the way it does for a consumer: YARD sees
    # `--plugin gfm` and requires "yard-gfm" by name.
    let!(:status) do
      Open3.capture3({ "RUBYLIB" => lib }, RbConfig.ruby, yard, "doc", "--no-save", "--no-stats",
                     chdir: project_dir).last
    end

    it { expect(status).to be_success }

    it "renders the alerts" do
      expect(generated("file.README.html")).to include('class="markdown-alert markdown-alert-note"')
    end

    it "copies the images" do
      expect(File).to exist(File.join(output_dir, "docs/img/logo.png"))
    end
  end
end
