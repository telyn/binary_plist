# frozen_string_literal: true

require "support/object_reader"
require "binary_plist/parser/object_readers/bool"

RSpec.describe BinaryPList::Parser::ObjectReaders::Bool do
  describe ".reads?" do
    subject { described_class.reads?(marker) }

    context "when marker is 0x09 (false)" do
      let(:marker) { 0x09 }

      it { is_expected.to be true }
    end

    context "when marker is 0x0A (true)" do
      let(:marker) { 0x0A }

      it { is_expected.to be true }
    end

    (0x00..0x08).each do |marker_value|
      context "when marker is 0x#{marker_value.to_s(16)}" do
        let(:marker) { marker_value }

        it { is_expected.to be false }
      end
    end

    (0x0B..0xFF).each do |marker_value|
      context "when marker is 0x#{marker_value.to_s(16)}" do
        let(:marker) { marker_value }

        it { is_expected.to be false }
      end
    end
  end

  describe "#read" do
    subject { described_class.new(nil, nil, nil, nil).read(marker) }

    context "when marker is 0x09 (false)" do
      let(:marker) { 0x09 }

      it { is_expected.to be false }
    end

    context "when marker is 0x0A (true)" do
      let(:marker) { 0x0A }

      it { is_expected.to be true }
    end

    include_examples "raises UnsupportedMarkerError when marker outside", (0x09..0x0A)
  end
end
