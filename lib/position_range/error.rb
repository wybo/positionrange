# frozen_string_literal: true

class PositionRange
  # Raised when a PositionRange is invalid. Carries the offending begin and
  # end positions, which are appended to the message.
  class Error < StandardError
    attr_reader :from_range, :to_range

    def initialize(from_range = nil, to_range = nil)
      @from_range = from_range
      @to_range = to_range
      super()
    end

    def message
      from_range || to_range ? "#{super}: #{from_range},#{to_range}" : super
    end
  end
end
