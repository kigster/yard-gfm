# frozen_string_literal: true

RSpec.describe YARD::GFM::Alert do
  describe ".for" do
    it { expect(described_class.for("NOTE")).to eq(described_class::KINDS["note"]) }
    it { expect(described_class.for("Caution").kind).to eq("caution") }
    it { expect(described_class.for("danger")).to be_nil }
    it { expect(described_class::KINDS.keys).to eq(%w[note tip important warning caution]) }
  end

  describe "an alert" do
    subject(:alert) { described_class.for("important") }

    its(:title) { is_expected.to eq("Important") }
    its(:css_class) { is_expected.to eq("markdown-alert markdown-alert-important") }
    its(:svg) { is_expected.to start_with('<svg class="octicon octicon-report" viewBox="0 0 16 16"') }
    its(:svg) { is_expected.to include('aria-hidden="true"') }
    its(:heading) { is_expected.to match(%r{\A<p class="markdown-alert-title"><svg .*</svg>Important</p>\z}) }

    describe "#wrap" do
      subject { alert.wrap("<p>Body.</p>") }

      it { is_expected.to start_with('<div class="markdown-alert markdown-alert-important"><p class=') }

      it { is_expected.to end_with("Important</p>\n<p>Body.</p>\n</div>") }
    end
  end
end
