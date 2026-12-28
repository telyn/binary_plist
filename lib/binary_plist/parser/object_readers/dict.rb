# frozen_string_literal: true

require "binary_plist/parser/object_readers/base"
require "binary_plist/parser/object_readers/int"

module BinaryPList
  module Parser
    module ObjectReaders
      class Dict < Base
        def self.reads?(marker)
          (0b1101_0000..0b1101_1111).include?(marker)
        end

        def read(marker)
          raise UnsupportedMarkerError, marker unless self.class.reads?(marker)

          @marker = marker

          # Binary plist dicts store all key refs first, then all
          # value refs. Collect every ref before resolving any of
          # them, since #object seeks the IO away from the dict body.
          key_refs = pair_count.times.map { read_objref }
          value_refs = pair_count.times.map { read_objref }

          key_refs.zip(value_refs).to_h do |key_ref, value_ref|
            [object(key_ref), object(value_ref)]
          end
        end

        private

        def pair_count
          @pair_count ||=
            if (@marker & 0xF) == 0xF
              Int.new(nil, io, offset_table, trailer).read(read_byte)
            else
              @marker & 0xF
            end
        end
      end
    end
  end
end
