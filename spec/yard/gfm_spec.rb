# frozen_string_literal: true

RSpec.describe YARD::GFM do
  it { expect(described_class::VERSION).to match(/\A\d+\.\d+\.\d+\z/) }
  it { expect(described_class.stylesheets).to eq(["css/yard-gfm.css"]) }
  it { expect(YARD::Templates::Engine.template_paths).to include(described_class::TEMPLATES_PATH) }
  it { expect(File).to exist(File.join(described_class::TEMPLATES_PATH, "default/fulldoc/html/css/yard-gfm.css")) }

  describe ".install!" do
    before { 2.times { described_class.install! } }

    it { expect(YARD::Templates::Engine.template_paths.count(described_class::TEMPLATES_PATH)).to eq(1) }
    it { expect(YARD::Templates::Template.extra_includes.count(described_class::HTML_TEMPLATES_ONLY)).to eq(1) }
  end

  describe "HTML_TEMPLATES_ONLY" do
    subject(:extension) { described_class::HTML_TEMPLATES_ONLY.call(options) }

    let(:options) { YARD::Templates::TemplateOptions.new.tap { |template_options| template_options.format = format } }

    context "with HTML output" do
      let(:format) { :html }

      it { is_expected.to eq(YARD::GFM::HtmlifyExtension) }
    end

    context "with text output" do
      let(:format) { :text }

      it { is_expected.to be_nil }
    end
  end

  describe ".render_alerts" do
    subject { described_class.render_alerts("<blockquote><p>[!NOTE]\nHi.</p></blockquote>") }

    it { is_expected.to include('class="markdown-alert markdown-alert-note"') }
  end

  describe ".publish_images", :fixture_project do
    subject { described_class.publish_images(html, document: "docs/guide.md", serializer: nil, root: project_dir) }

    let(:html) { %(<img src="img/chart.png">) }

    before { build_project }

    it { is_expected.to eq(%(<img src="docs/img/chart.png">)) }
  end
end
