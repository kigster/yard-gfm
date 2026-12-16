# frozen_string_literal: true

RSpec.describe YARD::GFM::ImagePublisher, :fixture_project do
  subject(:published) { publisher.call(html, document:, copy:) }

  let(:publisher) { described_class.new(root: project_dir, serializer:, logger:) }
  let(:serializer) { YARD::Serializers::FileSystemSerializer.new(basepath: output_dir) }
  let(:logger) { instance_double(YARD::Logger, warn: nil) }
  let(:document) { "README.md" }
  let(:copy) { true }

  before { build_project }

  context "with images referenced by repository-relative paths" do
    let(:html) { %(<p><img src="docs/img/logo.png" alt="logo"> <img alt='demo' src='demo/demo.gif'></p>) }

    it { is_expected.to eq(html) }

    it "copies each image under its own path" do
      published
      expect(File.binread(File.join(output_dir, "docs/img/logo.png"))).to eq(FixtureProject::IMAGE_BYTES)
      expect(File.binread(File.join(output_dir, "demo/demo.gif"))).to eq(FixtureProject::IMAGE_BYTES)
    end
  end

  context "with an image relative to a document in a subdirectory" do
    let(:document) { "docs/guide.md" }
    let(:html) { %(<img alt="chart" src="img/chart.png?raw=true" class="wide">) }

    it { is_expected.to eq(%(<img alt="chart" src="docs/img/chart.png?raw=true" class="wide">)) }

    it "copies it under its path from the project root" do
      published
      expect(File).to exist(File.join(output_dir, "docs/img/chart.png"))
    end
  end

  context "with a percent-encoded path that needs rewriting" do
    let(:document) { "docs/guide.md" }
    let(:html) { %(<img src=img/my%20chart.png>) }

    before do
      FileUtils.cp(File.join(project_dir, "docs/img/chart.png"), File.join(project_dir, "docs/img/my chart.png"))
    end

    it { is_expected.to eq(%(<img src="docs/img/my%20chart.png">)) }
  end

  context "with sources that are not local files" do
    let(:html) do
      %(<img src="https://example.com/a.png"><img src="data:image/png;base64,AAAA"><img src="#top"><img alt="none">)
    end

    it { is_expected.to eq(html) }

    it "copies nothing and warns about nothing" do
      published
      expect(Dir.exist?(output_dir)).to be(false)
      expect(logger).not_to have_received(:warn)
    end
  end

  context "with images that must not be copied" do
    let(:html) do
      %(<img src="docs/img/missing.png"><img src="../outside.png"><img src="docs/img/linked.png"><img src=".env">)
    end

    it { is_expected.to eq(html) }

    it "warns once per image and copies nothing" do
      published
      expect(Dir.exist?(output_dir)).to be(false)
      expect(logger).to have_received(:warn).exactly(4).times
    end

    it "names the document, the image and the reason" do
      published
      expect(logger).to have_received(:warn)
        .with("yard-gfm: README.md shows the image docs/img/missing.png, which is not copied because it does not exist")
    end
  end

  context "when told not to copy" do
    let(:copy) { false }
    let(:document) { "docs/guide.md" }
    let(:html) { %(<img src="img/chart.png"><img src="img/missing.png">) }

    it { is_expected.to eq(%(<img src="docs/img/chart.png"><img src="img/missing.png">)) }

    it "neither copies nor warns" do
      published
      expect(Dir.exist?(output_dir)).to be(false)
      expect(logger).not_to have_received(:warn)
    end
  end

  context "without a serializer" do
    let(:serializer) { nil }
    let(:html) { %(<img src="docs/img/logo.png">) }

    it { is_expected.to eq(html) }
    it { expect { published }.not_to raise_error }
  end

  context "with something that is not a String" do
    let(:html) { nil }

    it { is_expected.to be_nil }
  end
end
