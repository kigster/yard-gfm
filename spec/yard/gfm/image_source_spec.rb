# frozen_string_literal: true

RSpec.describe YARD::GFM::ImageSource do
  subject(:source) { described_class.new(raw:) }

  context "with a repository-relative path" do
    let(:raw) { "docs/img/a%20b.png?raw=true#top" }

    it { is_expected.to be_local }
    its(:path) { is_expected.to eq("docs/img/a b.png") }
    its(:suffix) { is_expected.to eq("?raw=true#top") }
  end

  context "with a plain path" do
    let(:raw) { "./demo/a.gif" }

    it { is_expected.to be_local }
    its(:path) { is_expected.to eq("./demo/a.gif") }
    its(:suffix) { is_expected.to eq("") }
  end

  context "with a stray percent sign" do
    let(:raw) { "img/100%.png" }

    its(:path) { is_expected.to eq("img/100%.png") }
  end

  %w[https://example.com/a.png HTTP://example.com/a.png //cdn.example.com/a.png data:image/png;base64,AAAA
     mailto:someone@example.com #anchor /site/absolute.png \\server\\share.png].each do |raw_source|
    context "with #{raw_source}" do
      let(:raw) { raw_source }

      it { is_expected.not_to be_local }
    end
  end

  context "with an empty source" do
    let(:raw) { "" }

    it { is_expected.not_to be_local }
  end
end
