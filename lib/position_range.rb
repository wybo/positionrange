# frozen_string_literal: true

#--#
# Copyright: (c) 2006-2026 Wybo Wiersma <mail@wybowiersma.net>
#
# MIT Licensed
#++#

require_relative "position_range/version"
require_relative "position_range/error"

# PositionRanges allow one to model ranges of text.
#
# PositionRanges can be compared, sorted and parsed from and to strings, and
# they can carry arbitrary attributes. You can do most interesting things
# with PositionRanges in a PositionRange::List.
#
# They are Ranges, and thus can be directly fed into the index-operator of
# strings.
#
# PositionRanges exclude the last position, so: first...last, not first..last
class PositionRange < Range
  include Comparable

  # Mainly used by PositionRange::List
  MAXIMUM_SIZE = 2**31
  MaximumSize = MAXIMUM_SIZE # kept for backwards compatibility

  # Regexp building block
  BLOCK_POSITION_RANGE = '(?:\d+,\d+)'

  # Check-regexp
  CHECK_POSITION_RANGE_RE = /\A#{BLOCK_POSITION_RANGE}\z/

  @attributes = []

  class << self
    # The names of all attributes that have been defined on PositionRanges
    # so far (as strings).
    attr_reader :attributes

    # Creates a PositionRange from a string.
    #
    # The syntax is:
    # <begin position>,<end position>
    #
    # Any keyword arguments are set as attributes on the new PositionRange.
    def from_s(position_range_string, **attributes)
      unless position_range_string.is_a?(String) && CHECK_POSITION_RANGE_RE.match?(position_range_string)
        raise ArgumentError, "Invalid position_range string given: #{position_range_string}"
      end

      first, last = position_range_string.split(",").map(&:to_i)
      new(first, last, **attributes)
    end

    # Defines the given name as an attribute on all PositionRanges.
    def define_attribute(name)
      name = name.to_s
      return if attributes.include?(name)

      raise ArgumentError, "Invalid attribute name: #{name}" unless name.match?(/\A[a-z_]\w*\z/i)
      if method_defined?(name) || private_method_defined?(name)
        raise ArgumentError, "Attribute name clashes with an existing method: #{name}"
      end

      attr_accessor name

      attributes << name
    end

    def inherited(subclass)
      super
      # subclasses share the attributes of PositionRange
      attributes = @attributes
      subclass.instance_variable_set(:@attributes, attributes)
    end
  end

  ### Constructors

  # Initializes a new PositionRange.
  #
  # Note that PositionRanges cannot be descending.
  #
  # Any keyword arguments are set as attributes, which is useful for
  # associating links, remarks or anything else with this range.
  def initialize(first, last, **attributes)
    raise Error.new(first, last), "Tried to create a negative PositionRange" if first.negative?
    raise Error.new(first, last), "Tried to create a descending PositionRange" if first > last
    if last > MAXIMUM_SIZE
      raise Error.new(first, last), "Tried to create a PositionRange that is larger than the MaximumSize"
    end

    attributes.each do |name, value|
      self.class.define_attribute(name)
      public_send(:"#{name}=", value)
    end

    super(first, last, true)
  end

  ### Methods

  # The names of all attributes defined on PositionRanges (as strings).
  def attributes = self.class.attributes

  # Returns the size of the range, that is last - first
  def size = self.end - self.begin

  # Duplicates the current object, including its attributes, except for the
  # two required arguments, which set the begin and end positions of the new
  # PositionRange.
  def new_dup(first, last)
    values = attributes.filter_map do |name|
      value = public_send(name)
      [name.to_sym, value] unless value.nil?
    end
    self.class.new(first, last, **values.to_h)
  end

  # Returns this PositionRange with the other one subtracted from it, or nil
  # if nothing remains.
  #
  # NOTE: The subtracted PositionRange must overlap with at least one side
  # of this one. If its begin-position is bigger than this one's and its
  # end position smaller than this one's, no meaningful output is
  # guaranteed.
  def -(other)
    if other.begin >= self.end || other.end <= self.begin
      self
    elsif other.begin < self.begin && other.end > self.end
      nil
    elsif other.end < self.end
      new_dup(other.end, self.end)
    elsif other.begin > self.begin
      new_dup(self.begin, other.begin)
    end
  end

  # Returns true if the other PositionRange overlaps with this one. Ranges
  # that merely touch each other don't overlap.
  def overlap?(other) = self.begin < other.end && other.begin < self.end

  # Returns true if there is overlap between the PositionRange given as
  # other, and this range (see overlap?).
  #
  # Other values are treated as Range normally does.
  def ===(other) = other.is_a?(PositionRange) ? overlap?(other) : super

  # Comparisons happen in two stages.
  #
  # First the begin-positions are compared.
  #
  #     4...5 > 1...3 => true
  #     2...3 > 1...3 => true
  #
  # If those are equal the end-positions are compared.
  #
  #     1...3 > 1...2 => true
  #
  # If the end-positions are equal as well, the ranges are equal.
  #
  #     1...2 == 1...2 => true
  def <=>(other)
    return nil unless other.is_a?(Range)

    (self.begin <=> other.begin).nonzero? || (self.end <=> other.end)
  end

  # Returns true if all attributes are equal to those of the other
  # PositionRange.
  def equal_attributes?(other)
    attributes.all? { public_send(it) == other.public_send(it) }
  end
  alias has_equal_pointer_attributes? equal_attributes? # kept for backwards compatibility

  # Turns a PositionRange into a string
  def to_s = "#{self.begin},#{self.end}"

  private

  # Allows the dynamic adding of attributes: assigning to an unknown
  # attribute defines it, and reading an unknown attribute returns nil.
  def method_missing(name, *arguments)
    if name.end_with?("=") && arguments.size == 1
      self.class.define_attribute(name.name.delete_suffix("="))
      public_send(name, *arguments)
    elsif arguments.empty?
      nil
    else
      super
    end
  end

  def respond_to_missing?(name, include_private = false)
    name.match?(/\A[a-z_]\w*=\z/i) || super
  end
end

require_relative "position_range/list"
