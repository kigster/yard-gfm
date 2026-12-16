# frozen_string_literal: true

RSpec.describe YARD::GFM::OutputDirectory do
  subject { described_class.writable?(serializer) }

  context "with the serializer `yard doc` uses" do
    let(:serializer) { YARD::Serializers::FileSystemSerializer.new(basepath: "doc") }

    it { is_expected.to be(true) }
  end

  context "with yard server's serializer" do
    let(:serializer) { YARD::Server::DocServerSerializer.new }

    it { is_expected.to be(false) }
  end

  context "with a blank basepath" do
    let(:serializer) { YARD::Serializers::FileSystemSerializer.new(basepath: "  ") }

    it { is_expected.to be(false) }
  end

  context "with a serializer that writes elsewhere" do
    let(:serializer) { YARD::Serializers::StdoutSerializer.new }

    it { is_expected.to be(false) }
  end

  context "with an unknown subclass of the file serializer" do
    let(:serializer) { Class.new(YARD::Serializers::FileSystemSerializer).new(basepath: "doc") }

    it { is_expected.to be(false) }
  end

  context "without a serializer" do
    let(:serializer) { nil }

    it { is_expected.to be(false) }
  end
end
