# frozen_string_literal: true

require "binary_plist/parser/object_readers/base"

module BinaryPList
  module Parser
    module ObjectReaders
      class Bool < Base
        def self.reads?(marker)
          (0x09..0x0A).include?(marker)
        end

        def read(marker)
          raise UnsupportedMarkerError, marker unless self.class.reads?(marker)

          marker == 0x0A
        end
      end
    end
  end
end
