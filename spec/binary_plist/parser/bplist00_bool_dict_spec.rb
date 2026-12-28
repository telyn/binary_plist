# frozen_string_literal: true

require "binary_plist/trailer"
require "binary_plist/parser/bplist00"

# End-to-end fixtures built by hand from the binary plist format:
# bool markers are 0x09 (false) / 0x0A (true); dict markers are
# 0xD0|count, followed by key/value object refs (0xDF: count is an
# int object first). See https://developer.apple.com/library/archive/
# documentation/DeveloperTools/Reference/PropertyListFormat/
# Reference/Articles/binaryPlistFormat.html
RSpec.describe BinaryPList::Parser::BPList00 do
  def build_bplist(objects, top_object: 0)
    offsets = []
    body = +""
    objects.each do |obj|
      offsets << 8 + body.bytesize
      body << obj
    end
    offset_table_offset = 8 + body.bytesize
    offset_table = offsets.pack("C*")
    trailer = BinaryPList::Trailer.new(0, 1, 1, objects.length, top_object, offset_table_offset)
    "bplist00".b + body + offset_table + trailer.pack
  end

  describe "#parse" do
    it "parses a top-level true" do
      expect(described_class.new(build_bplist([[0x0A].pack("C*")])).parse).to be true
    end

    it "parses a top-level false" do
      expect(described_class.new(build_bplist([[0x09].pack("C*")])).parse).to be false
    end

    it "parses a dict with string keys, an int value and a bool value" do
      objects = [
        [0xD2, 1, 3, 2, 4].pack("C*"), # dict: keys 1,3 then values 2,4 => a=>1, b=>true
        [0x51].pack("C*") + "a",       # ascii string "a"
        [0x10, 1].pack("C*"),           # int 1
        [0x51].pack("C*") + "b",       # ascii string "b"
        [0x0A].pack("C*"),              # true
      ]
      expect(described_class.new(build_bplist(objects)).parse)
        .to eq({ "a" => 1, "b" => true })
    end

    it "parses an empty dict" do
      expect(described_class.new(build_bplist([[0xD0].pack("C*")])).parse).to eq({})
    end
  end
end
