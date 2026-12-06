# frozen_string_literal: true

require_relative "test_helper"

class PositionRangeTest < Minitest::Test
  ### Initialization

  def test_initialization
    p = PositionRange.new(2, 6, mooo: 88)

    assert_equal 2, p.first
    assert_equal 6, p.last
    assert_equal 88, p.mooo
  end

  def test_initialization_exceptions
    assert_raises(PositionRange::Error) do
      PositionRange.new(4, 2)
    end
    assert_raises(PositionRange::Error) do
      PositionRange.new(-1, 3)
    end
  end

  ### Parsing

  def test_parsing
    assert_equal PositionRange.new(1, 4), PositionRange.from_s("1,4")
    assert_equal "1,3", PositionRange.new(1, 3).to_s
  end

  def test_parsing_exceptions
    assert_raises(ArgumentError) do
      PositionRange.from_s("4,,2")
    end
  end

  ### Methods

  def test_define_attribute
    p = PositionRange.new(1, 2, kk: 0)

    assert_respond_to p, "kk"
    p.kk = 3

    assert_equal 3, p.kk
    p.lll = 5

    assert_equal 5, p.lll
    p2 = PositionRange.new(1, 2)

    assert_includes p2.attributes, "kk"
    assert_includes p2.attributes, "lll"
  end

  def test_dynamic_attributes
    p = PositionRange.new(1, 3, blah: 2)

    assert_equal 2, p.blah
    k = PositionRange.new(2, 44, blah: 7)

    assert_equal 7, k.blah
    assert_equal 2, p.blah
  end

  def test_size
    assert_equal 3, PositionRange.new(1, 4).size
  end

  def test_new_dup
    p = PositionRange.new(1, 3)
    p.authorship = "a"
    p.link = 34

    pd = p.new_dup(4, 6)

    assert_equal p.authorship, pd.authorship
    assert_equal p.link, pd.link
  end

  def test_substraction
    p1 = PositionRange.new(11, 20)
    p2 = PositionRange.new(16, 25)

    assert_equal PositionRange.new(11, 16), p1 - p2

    p3 = PositionRange.new(10, 11)

    assert_equal PositionRange.new(11, 20), p1 - p3

    p4 = PositionRange.new(19, 21)

    assert_equal PositionRange.new(11, 19), p1 - p4

    p5 = p1.dup

    assert_nil p1 - p5

    p6 = PositionRange.new(30, 80)

    assert_equal p1, p1 - p6

    p7 = PositionRange.new(2, 4)
    p8 = PositionRange.new(3, 4)

    assert_equal PositionRange.new(2, 3), p7 - p8
  end

  def test_eq_eq_eq
    p1 = PositionRange.new(1, 5)
    p2 = PositionRange.new(4, 10)

    assert_operator p1, :===, p2

    p3 = PositionRange.new(2, 3)

    assert_operator p1, :===, p3

    p4 = PositionRange.new(15, 90)

    refute_operator(p1, :===, p4)
  end

  def test_comparison
    p1 = PositionRange.new(1, 3)
    p2 = PositionRange.new(2, 3)

    assert_operator p1, :<, p2

    p1 = PositionRange.new(1, 3)
    p2 = PositionRange.new(1, 2)

    assert_operator p1, :>, p2

    p1 = PositionRange.new(1, 3)
    p2 = PositionRange.new(1, 3)

    assert_equal p1, p2
  end

  def test_has_equal_pointer_attributes
    p1 = PositionRange.new(1, 3)
    p1.link = "aa"
    p2 = PositionRange.new(7, 13)
    p2.link = "aa"
    p2.authorship = 3

    refute p1.has_equal_pointer_attributes?(p2)
    p2.authorship = nil

    assert p1.has_equal_pointer_attributes?(p2)
    p2.link = "ac"

    refute p1.has_equal_pointer_attributes?(p2)
  end

  ### Edge cases

  def test_initialization_edge_cases
    assert_equal 0, PositionRange.new(3, 3).size
    assert_predicate PositionRange.new(0, 4), :exclude_end?
    assert_equal PositionRange::MAXIMUM_SIZE, PositionRange.new(0, PositionRange::MAXIMUM_SIZE).size
    assert_equal PositionRange::MAXIMUM_SIZE, PositionRange::MaximumSize

    error = assert_raises(PositionRange::Error) do
      PositionRange.new(0, PositionRange::MAXIMUM_SIZE + 1)
    end
    assert_match(/larger than the MaximumSize/, error.message)
  end

  def test_error_carries_positions
    error = assert_raises(PositionRange::Error) { PositionRange.new(4, 2) }
    assert_equal 4, error.from_range
    assert_equal 2, error.to_range
    assert_equal "Tried to create a descending PositionRange: 4,2", error.message
    assert_kind_of StandardError, error
  end

  def test_parsing_edge_cases
    range = PositionRange.from_s("10,20", link: :a)

    assert_equal 10, range.begin
    assert_equal 20, range.end
    assert_equal :a, range.link

    ["", "1", "1,", ",2", "a,b", "-1,2", "1,2\n", "1,2:3,4", " 1,2", nil, 12].each do |invalid|
      assert_raises(ArgumentError, "#{invalid.inspect} should be invalid") do
        PositionRange.from_s(invalid)
      end
    end
    # descending ranges parse, but are not valid ranges
    assert_raises(PositionRange::Error) { PositionRange.from_s("5,2") }
  end

  def test_is_a_range
    range = PositionRange.new(1, 3)

    assert_kind_of Range, range
    assert_equal "bc", "abcdef"[range]
    assert_equal [1, 2], range.to_a
    assert_equal "1...3", range.inspect
    assert_equal (1...3), range
  end

  def test_unknown_attributes_are_nil
    range = PositionRange.new(1, 3)

    assert_nil range.never_assigned_attribute
    assert_raises(NoMethodError) { range.never_assigned_attribute(1) }
    assert_respond_to range, :some_new_attribute=
  end

  def test_attribute_names_are_validated
    assert_raises(ArgumentError) { PositionRange.new(1, 3, size: 5) }
    assert_raises(ArgumentError) { PositionRange.new(1, 3, "not valid": 5) }
    refute_includes PositionRange.attributes, "size"
  end

  def test_attributes_are_shared_with_subclasses
    subclass = Class.new(PositionRange)
    range = subclass.new(1, 3, shared_with_subclass: 1)

    assert_includes PositionRange.attributes, "shared_with_subclass"
    assert_same PositionRange.attributes, subclass.attributes
    assert_instance_of subclass, range.new_dup(2, 4)
    assert_equal 1, range.new_dup(2, 4).shared_with_subclass
  end

  def test_new_dup_does_not_touch_the_original
    range = PositionRange.new(1, 3, link: 7)
    copy = range.new_dup(5, 9)
    copy.link = 8

    assert_equal 7, range.link
    assert_equal PositionRange.new(1, 3), range
    assert_equal PositionRange.new(5, 9), copy
  end

  def test_substraction_edge_cases
    range = PositionRange.new(10, 20, link: :kept)
    # completely covered
    assert_nil range - PositionRange.new(5, 25)
    assert_nil range - PositionRange.new(10, 20)
    # touching, so nothing is removed
    assert_same range, range - PositionRange.new(20, 30)
    assert_same range, range - PositionRange.new(0, 10)
    # attributes are maintained
    assert_equal :kept, (range - PositionRange.new(15, 25)).link
    # covered up to the end, starting at the beginning
    assert_equal PositionRange.new(15, 20), range - PositionRange.new(10, 15)
    assert_equal PositionRange.new(10, 15), range - PositionRange.new(15, 20)
  end

  def test_eq_eq_eq_edge_cases
    range = PositionRange.new(5, 10)
    # normal Range behaviour for other values
    assert_operator range, :===, 5
    assert_operator range, :===, 9
    refute_operator range, :===, 10
    refute_operator range, :===, "a"
    # touching ranges don't overlap
    refute_operator range, :===, PositionRange.new(10, 15)
    refute_operator range, :===, PositionRange.new(0, 5)
    assert_operator range, :===, PositionRange.new(9, 15)
    assert_operator range, :===, PositionRange.new(0, 6)
    assert_operator range, :===, PositionRange.new(0, 20)
    assert range.overlap?(PositionRange.new(7, 7))
    refute range.overlap?(PositionRange.new(0, 4))
    # symmetrical
    assert_operator PositionRange.new(6, 7), :===, range
    assert_operator range, :===, PositionRange.new(6, 7)
    assert_operator range, :===, range
  end

  def test_comparison_edge_cases
    range = PositionRange.new(1, 3)

    assert_nil range <=> nil
    assert_nil range <=> "1,3"
    refute_equal range, nil
    refute_equal range, "1,3"
    assert_equal [PositionRange.new(0, 9), PositionRange.new(1, 2), range, PositionRange.new(2, 2)],
                 [range, PositionRange.new(2, 2), PositionRange.new(1, 2), PositionRange.new(0, 9)].sort
    assert range.between?(PositionRange.new(1, 2), PositionRange.new(1, 4))
    # attributes don't matter for equality
    assert_equal range, PositionRange.new(1, 3, link: :other)
  end

  def test_equal_attributes
    assert PositionRange.new(1, 3).equal_attributes?(PositionRange.new(7, 9))
    refute PositionRange.new(1, 3, link: 1).equal_attributes?(PositionRange.new(1, 3))
  end
end
