# frozen_string_literal: true

RSpec.describe YARD::GFM::ProjectFile, :fixture_project do
  subject(:resolution) { described_class.new(root: project_dir).resolve(path, document:) }

  let(:document) { "README.md" }

  before { build_project }

  context "with an image beside the README" do
    let(:path) { "docs/img/logo.png" }

    it { is_expected.to be_ok }
    its(:relative) { is_expected.to eq("docs/img/logo.png") }
    its(:absolute) { is_expected.to eq(File.join(project_dir, "docs/img/logo.png")) }
  end

  context "with a path relative to a document in a subdirectory" do
    let(:document) { "docs/guide.md" }
    let(:path) { "img/chart.png" }

    it { is_expected.to be_ok }
    its(:relative) { is_expected.to eq("docs/img/chart.png") }
  end

  context "with an absolute document path" do
    let(:document) { File.join(project_dir, "docs/guide.md") }
    let(:path) { "./img/chart.png" }

    its(:relative) { is_expected.to eq("docs/img/chart.png") }
  end

  context "with a path that climbs out of the project" do
    let(:path) { "../outside.png" }

    it { is_expected.not_to be_ok }
    its(:relative) { is_expected.to be_nil }
    its(:problem) { is_expected.to eq("it is outside the project root") }
  end

  context "with a path that climbs out and back in" do
    let(:document) { "docs/guide.md" }
    let(:path) { "../demo/demo.gif" }

    it { is_expected.to be_ok }
    its(:relative) { is_expected.to eq("demo/demo.gif") }
  end

  context "with a symlink that points outside the project" do
    let(:path) { "docs/img/linked.png" }

    its(:problem) { is_expected.to eq("a symlink takes it outside the project root") }
  end

  context "with a missing file" do
    let(:path) { "docs/img/missing.png" }

    its(:problem) { is_expected.to eq("it does not exist") }
    its(:relative) { is_expected.to eq("docs/img/missing.png") }
  end

  context "with a file that is not an image" do
    let(:path) { ".env" }

    its(:problem) { is_expected.to eq("it is not an image") }
  end

  context "with a directory named like an image" do
    let(:path) { "docs/folder.png" }

    before { FileUtils.mkdir_p(File.join(project_dir, path)) }

    its(:problem) { is_expected.to eq("it is not a regular file") }
  end

  context "with an upper-case extension" do
    let(:path) { "docs/img/BANNER.PNG" }

    before { FileUtils.cp(File.join(project_dir, "docs/img/logo.png"), File.join(project_dir, path)) }

    it { is_expected.to be_ok }
  end
end
