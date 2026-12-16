# frozen_string_literal: true

RSpec.describe YARD::GFM::AlertRenderer do
  subject(:rendered) { described_class.new.call(html) }

  let(:alert_kinds) { rendered.scan(/markdown-alert-(note|tip|important|warning|caution)"/).flatten }

  context "with the marker and the body in one paragraph" do
    let(:html) { "<blockquote>\n<p>[!NOTE]\nUseful <em>information</em>.</p>\n</blockquote>" }

    it { is_expected.to start_with('<div class="markdown-alert markdown-alert-note">') }
    it { is_expected.to end_with("Note</p>\n<p>Useful <em>information</em>.</p>\n</div>") }
    it { is_expected.not_to include("[!NOTE]", "blockquote") }
  end

  context "with the marker alone in its paragraph" do
    let(:html) { "<blockquote>\n  <p>[!TIP]</p>\n\n  <p>Body.</p>\n</blockquote>" }

    it { is_expected.to end_with("Tip</p>\n<p>Body.</p>\n</div>") }
  end

  context "with a hard line break after the marker" do
    let(:html) { "<blockquote><p>[!IMPORTANT]<br />\nBody.</p></blockquote>" }

    it { is_expected.to end_with("Important</p>\n<p>Body.</p>\n</div>") }
  end

  context "with attributes on the tags" do
    let(:html) { %(<blockquote dir="auto"><p dir="auto">[!WARNING]\nBody.</p></blockquote>) }

    it { is_expected.to end_with(%(Warning</p>\n<p dir="auto">Body.</p>\n</div>)) }
  end

  %w[note Tip IMPORTANT wArNiNg caution].each do |marker|
    context "with the marker [!#{marker}]" do
      let(:html) { "<blockquote><p>[!#{marker}]\nBody.</p></blockquote>" }

      it { expect(alert_kinds).to eq([marker.downcase]) }
    end
  end

  context "with text after the marker on the same line" do
    let(:html) { "<blockquote><p>[!NOTE] Body.</p></blockquote>" }

    it { is_expected.to eq(html) }
  end

  context "with an unknown marker" do
    let(:html) { "<blockquote><p>[!DANGER]\nBody.</p></blockquote>" }

    it { is_expected.to eq(html) }
  end

  context "with an ordinary blockquote" do
    let(:html) { "<p>Before [!NOTE]</p>\n<blockquote>\n<p>Just a quote.</p>\n</blockquote>" }

    it { is_expected.to eq(html) }
  end

  context "with a marker inside a code block" do
    let(:html) { "<pre><code>&gt; [!NOTE]\n&gt; not an alert</code></pre>" }

    it { is_expected.to eq(html) }
  end

  context "with an alert inside another blockquote" do
    let(:html) { "<blockquote><p>Outer.</p><blockquote><p>[!NOTE]\nInner.</p></blockquote></blockquote>" }

    it { is_expected.to eq(html) }
  end

  context "with a marker inside a list in the blockquote" do
    let(:html) { "<blockquote><ul><li><p>[!NOTE]\nItem.</p></li></ul></blockquote>" }

    it { is_expected.to eq(html) }
  end

  context "with a nested blockquote in the alert's body" do
    let(:html) { "<blockquote><p>[!NOTE]\nBody.</p><blockquote><p>Quoted.</p></blockquote><p>After.</p></blockquote>" }

    it { is_expected.to end_with("<p>Body.</p><blockquote><p>Quoted.</p></blockquote><p>After.</p>\n</div>") }
  end

  context "with a blockquote that never closes" do
    let(:html) { "<blockquote><p>[!NOTE]\nBody.</p>" }

    it { is_expected.to eq(html) }
  end

  context "with a stray closing tag" do
    let(:html) { "</blockquote><blockquote><p>[!TIP]\nBody.</p></blockquote>" }

    it { is_expected.to start_with('</blockquote><div class="markdown-alert markdown-alert-tip">') }
  end

  context "with blockquotes a provider merged into one (redcarpet does)" do
    let(:html) do
      "<blockquote>\n<p>A quote.</p>\n\n<p>[!WARNING]</p>\n\n<p>First.</p>\n\n<p>[!CAUTION]\nSecond.</p>\n</blockquote>"
    end

    it { expect(alert_kinds).to eq(%w[warning caution]) }
    it { is_expected.to start_with("<blockquote>\n<p>A quote.</p>\n</blockquote>\n<div") }
    it { is_expected.to include("Warning</p>\n<p>First.</p>\n</div>") }
    it { is_expected.to end_with("Caution</p>\n<p>Second.</p>\n</div>") }
  end

  context "with several alerts among other content" do
    let(:html) do
      "<p>Intro.</p>\n<blockquote><p>[!NOTE]\nOne.</p></blockquote>\n<p>Middle.</p>\n" \
        "<blockquote><p>[!TIP]\nTwo.</p></blockquote>\n<p>End.</p>"
    end

    it { expect(alert_kinds).to eq(%w[note tip]) }
    it { is_expected.to start_with("<p>Intro.</p>\n<div") }
    it { is_expected.to include("</div>\n<p>Middle.</p>\n<div") }
    it { is_expected.to end_with("</div>\n<p>End.</p>") }
  end

  context "with multi-byte text around and inside the alerts" do
    let(:html) { "<p>Café ✓</p>\n<blockquote><p>[!NOTE]\nÜber 🚀.</p></blockquote>\n<p>Fin ✓</p>" }

    it { is_expected.to start_with("<p>Café ✓</p>\n<div") }
    it { is_expected.to include("Note</p>\n<p>Über 🚀.</p>\n</div>") }
    it { is_expected.to end_with("</div>\n<p>Fin ✓</p>") }
  end

  context "with a very large input" do
    # 40,000 markers in each of the three shapes that made the first version
    # quadratic: one merged blockquote, markers inside list items, and
    # separate blockquotes, all with multi-byte text. The quadratic version
    # needed minutes for this; the linear one takes well under a second, so
    # the generous bound holds on a slow CI runner without going flaky.
    let(:count) { 40_000 }
    let(:html) do
      "<blockquote>#{"<p>[!NOTE]\né</p>\n" * count}</blockquote>\n" \
      "<blockquote><ul>#{"<li><p>[!TIP]\né</p></li>\n" * count}</ul></blockquote>\n" +
        ("<blockquote><p>[!CAUTION]\n✓</p></blockquote>\n" * count)
    end

    it "renders every top-level alert in linear time" do
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      kinds = alert_kinds.tally
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started

      expect(kinds).to eq("note" => count, "caution" => count)
      expect(elapsed).to be < 10
    end
  end

  context "with HTML that has no marker at all" do
    let(:html) { "<blockquote><p>Plain.</p></blockquote>" }

    it { is_expected.to be(html) }
  end

  context "with nil" do
    let(:html) { nil }

    it { is_expected.to be_nil }
  end
end
