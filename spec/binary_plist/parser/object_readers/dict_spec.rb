# frozen_string_literal: true

require "support/object_reader"
require "binary_plist/parser/object_readers/dict"
require "binary_plist/parser/offset_table"
require "binary_plist/trailer"

RSpec.describe BinaryPList::Parser::ObjectReaders::Dict do
  describe ".reads?" do
    subject { described_class.reads?(marker) }

    (0x00...0xD0).each do |marker_value|
      context "when marker is 0x#{marker_value.to_s(16)}" do
        let(:marker) { marker_value }

        it { is_expected.to be false }
      end
    end

    (0xD0..0xDF).each do |marker_value|
      context "when marker is 0x#{marker_value.to_s(16)}" do
        let(:marker) { marker_value }

        it { is_expected.to be true }
      end
    end

    (0xE0..0xFF).each do |marker_value|
      context "when marker is 0x#{marker_value.to_s(16)}" do
        let(:marker) { marker_value }

        it { is_expected.to be false }
      end
    end
  end

  describe "#read" do
    subject do
      described_class.new(main_class, io, fake_offset_table, trailer).read(marker)
    end

    include_examples "raises UnsupportedMarkerError when marker outside", (0xD0..0xDF)

    # Same fake setup as array_spec: object_offset(n) = n + 8, and the
    # FakeObjectReader returns the marker byte at that offset, so
    # object(1) => 1, object(2) => 2, etc. The dict body is a flat list
    # of key/value object refs.
    class FakeObjectReader < BinaryPList::Parser::ObjectReaders::Base
      def self.reads?(marker)
        true
      end

      def read(marker)
        marker
      end
    end

    let(:main_class) { Struct.new(:readers).new([FakeObjectReader]) }
    let(:fake_offset_table) do
      fake = double(BinaryPList::Parser::OffsetTable)
      allow(fake).to receive(:object_offset) { |x| x + 8 }
      fake
    end
    let(:bplist) { "bplist00" + (0..255).to_a.pack("C*") + [marker].pack("C") + dict_body }
    let(:io) { StringIO.new(bplist) }
    before { io.seek(-dict_body.length, File::SEEK_END) }
    let(:trailer) do
      BinaryPList::Trailer.new(0, 1, object_ref_size, num_objects, 0, offset_table_offset)
    end
    let(:offset_table_offset) { bplist.length }
    let(:object_ref_size) { 1 }
    let(:num_objects) { 257 }
    let(:dict_body) { "" }

    context "with valid marker" do
      let(:marker) { 0xD0 + pair_count }

      context "when pair_count is 0" do
        let(:pair_count) { 0 }

        it { is_expected.to eq({}) }
      end

      context "when pair_count is 2" do
        let(:pair_count) { 2 }
        # Key refs first, then value refs: keys 1, 3 -> values 2, 4.
        let(:dict_body) { [1, 3, 2, 4].pack("C*") }

        it { is_expected.to eq({ 1 => 2, 3 => 4 }) }
      end

      context "when pair_count is 0xF (length follows as an int object)" do
        let(:pair_count) { 0xF }
        let(:dict_body) { length_int + [1, 3, 2, 4].pack("C*") }
        let(:length_int) { [0b0001_0000, 2].pack("C*") }

        it { is_expected.to eq({ 1 => 2, 3 => 4 }) }
      end
    end
  end
end
