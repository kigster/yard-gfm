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
        expect(readme.scan(/markdown-alert markdown-alert-(\w+)"/).flatten).to eq(%w[note warning])
        expect(readme).to include("Lowercase marker, body in its own paragraph.")
        expect(readme).to match(%r{<blockquote>\s*<p>A plain quote stays a quote.</p>\s*</blockquote>})
        expect(readme).not_to include("[!NOTE]")
      end

      it "renders the same alerts on index.html" do
        expect(generated("index.html").scan(/markdown-alert markdown-alert-(\w+)"/).flatten).to eq(%w[note warning])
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
        expect(File).not_to exist(File.join(output_dir, "docs/img/linked.png"))
        expect(File).not_to exist(File.join(project_dir, "outside.png"))
        expect(File).not_to exist(File.join(output_dir, ".env"))
        expect(File).not_to exist(File.join(output_dir, "docs/img/missing.png"))
      end

      it "warns once about each image it does not copy" do
        %w[docs/img/missing.png ../outside.png docs/img/linked.png .env].each do |image|
          expect(log.scan("the image #{image}, which").size).to eq(1)
        end
      end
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
