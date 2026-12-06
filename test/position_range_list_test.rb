# frozen_string_literal: true

require_relative "test_helper"

class PositionRangeListTest < Minitest::Test
  ### Parsing & Creating

  def test_parsing
    assert_equal PositionRange::List.new([PositionRange.new(2, 8)]),
                 PositionRange::List.from_s("2,8")
    assert_equal PositionRange::List.new([PositionRange.new(1, 2), PositionRange.new(1, 5),
                                          PositionRange.new(3, 4)]), PositionRange::List.from_s("1,2:1,5:3,4")
    assert_equal PositionRange::List.new([PositionRange.new(1, 1), PositionRange.new(1, 3),
                                          PositionRange.new(3, 3)]), PositionRange::List.from_s("1,1:1,3:3,3")
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("")

    assert_equal "1,3:4,6",
                 PositionRange::List.new([PositionRange.new(1, 3), PositionRange.new(4, 6)]).to_s
    assert_equal "",
                 PositionRange::List.new.to_s

    assert_raises(ArgumentError) do
      PositionRange::List.from_s("1,2-3,4")
    end
  end

  def test_around
    assert_equal PositionRange::List.from_s("0,5"),
                 PositionRange::List.around("12345")
    assert_equal PositionRange::List.from_s("0,3"),
                 PositionRange::List.around([1, 2, 3])
    assert_equal PositionRange::List.new,
                 PositionRange::List.around("")
  end

  ### Getters

  def test_range_size
    assert_equal 5, PositionRange::List.from_s("2,4:5,8").range_size
    assert_equal 8, PositionRange::List.from_s("1,4:22,24:5,8").range_size
    assert_equal 0, PositionRange::List.new.range_size
  end

  def test_below
    assert PositionRange::List.from_s("1,3:5,6").below?(7)
    assert PositionRange::List.from_s("0,408:500,520").below?(520)
    assert PositionRange::List.from_s("43,48").below?(559)
    refute PositionRange::List.from_s("0,408:500,520").below?(519)
  end

  def test_within
    assert PositionRange::List.from_s("1,3:5,6").within?(
      PositionRange::List.from_s("0,8")
    )
    assert PositionRange::List.from_s("1,3:5,6").within?(
      PositionRange::List.from_s("1,6")
    )
    assert PositionRange::List.from_s("5,6:1,3").within?(
      PositionRange::List.from_s("1,6")
    )

    refute PositionRange::List.from_s("5,7:1,3").within?(
      PositionRange::List.from_s("1,6")
    )
    refute PositionRange::List.from_s("0,408:500,520").within?(
      PositionRange::List.from_s("0,519")
    )
  end

  def test_index
    p = PositionRange::List.from_s("1,5:7,9")

    assert_equal 0, p.index(PositionRange.new(1, 5))
    assert_equal 1, p.index(PositionRange.new(7, 9))

    assert_nil p.index(PositionRange.new(7, 9, attrobo: 1),
                       dont_ignore_attributes: true)

    p = PositionRange::List.new([PositionRange.new(1, 5, attrobo: 1),
                                 PositionRange.new(1, 5, attrobo: 2)])

    assert_equal 0, p.index(PositionRange.new(1, 5, attrobo: 2))
    assert_equal 1, p.index(PositionRange.new(1, 5, attrobo: 2),
                            dont_ignore_attributes: true)
  end

  ### Lowlevel methods

  def test_intersection
    assert_equal PositionRange::List.from_s("3,5:8,11"),
                 PositionRange::List.from_s("1,5:8,17") &
                 PositionRange::List.from_s("3,11")

    assert_equal PositionRange::List.from_s("10,13"),
                 PositionRange::List.from_s("3,5:10,16") &
                 PositionRange::List.from_s("10,13")

    assert_equal PositionRange::List.from_s("4,11:13,21:22,29:35,42:62,68:342,349:357,360"),
                 PositionRange::List.from_s("4,11:13,21:22,29:35,42:62,68:342,349:357,360:410,420") &
                 PositionRange::List.from_s("0,408")

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("3,7") &
                 PositionRange::List.from_s("200,205")
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("4,77") &
                 PositionRange::List.new
    assert_equal PositionRange::List.new,
                 PositionRange::List.new &
                 PositionRange::List.new
  end

  def test_substract
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("2,7") -
                 PositionRange::List.from_s("1,8")

    assert_equal PositionRange::List.from_s("2,6:7,12"),
                 PositionRange::List.from_s("1,15") -
                 PositionRange::List.from_s("1,2:6,7:12,20")

    assert_equal PositionRange::List.from_s("1,2:5,8"),
                 PositionRange::List.from_s("1,8") -
                 PositionRange::List.from_s("2,5")

    assert_equal PositionRange::List.from_s("1,3:9,11"),
                 PositionRange::List.from_s("1,5:7,11") -
                 PositionRange::List.from_s("3,9")

    assert_equal PositionRange::List.from_s("1,2:8,9:13,15:20,21"),
                 PositionRange::List.from_s("1,3:7,9:13,15:19,21") -
                 PositionRange::List.from_s("2,8:10,11:18,20:21,50")

    assert_equal PositionRange::List.from_s("1,3:6,8"),
                 PositionRange::List.from_s("1,5:4,8") -
                 PositionRange::List.from_s("3,6")

    assert_equal PositionRange::List.from_s("10,14"),
                 PositionRange::List.from_s("3,5:10,16") -
                 PositionRange::List.from_s("0,10:14,200000")

    assert_equal PositionRange::List.from_s("3,5:10,16"),
                 PositionRange::List.from_s("3,5:10,16") -
                 PositionRange::List.from_s("21,2147483647")

    assert_equal PositionRange::List.from_s("3,5"),
                 PositionRange::List.from_s("3,5:10,16") -
                 PositionRange::List.from_s("6,2147483647")

    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("5,15:16,25") -
                 PositionRange::List.from_s("5,15:16,25:10,20")

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("2,5") -
                 PositionRange::List.from_s("2,5")
    assert_equal PositionRange::List.new,
                 PositionRange::List.new -
                 PositionRange::List.from_s("2,3")
    assert_equal PositionRange::List.new,
                 PositionRange::List.new -
                 PositionRange::List.new

    # attributes
    p1 = PositionRange.new(1, 5, attr: 1)
    p2 = PositionRange.new(1, 5, attr: 2)

    assert_equal PositionRange::List.new([p1]),
                 PositionRange::List.new([p1]) - PositionRange::List.new([p2])

    assert_equal PositionRange::List.new,
                 PositionRange::List.new([p1]).substract!(
                   PositionRange::List.new([p2]), ignore_attributes: true
                 )

    old = PositionRange::List.from_s("5,15:16,25")
    new = old.dup << PositionRange.new(10, 20, attr: 5)

    assert_equal PositionRange::List.new, old - new

    # dup-alternatives
    p = PositionRange::List.from_s("1,15")
    to_p = PositionRange::List.from_s("2,6:7,12")

    assert_equal to_p, p.substract(
      PositionRange::List.from_s("1,2:6,7:12,20")
    )
    refute_equal p, to_p

    assert_equal to_p, p.substract!(
      PositionRange::List.from_s("1,2:6,7:12,20")
    )
    assert_equal p, to_p
  end

  def test_delete
    # dup-alternatives
    p = PositionRange::List.from_s("1,5:4,8")
    to_p = PositionRange::List.from_s("1,3:6,8")

    assert_equal to_p, p.delete(PositionRange.new(3, 6))
    refute_equal p, to_p

    assert_equal to_p, p.delete!(PositionRange.new(3, 6))
    assert_equal p, to_p
  end

  def test_invert
    # default maximum size
    assert_equal PositionRange::List.from_s("0,5:15,#{PositionRange::MaximumSize}"),
                 PositionRange::List.from_s("5,15").invert!
    assert_equal PositionRange::List.from_s("1,5:15,#{PositionRange::MaximumSize}"),
                 PositionRange::List.from_s("0,1:5,15").invert!
    assert_equal PositionRange::List.from_s("15,#{PositionRange::MaximumSize}"),
                 PositionRange::List.from_s("0,5:5,15").invert!

    # specified maximum size
    assert_equal PositionRange::List.from_s("0,5:6,17:21,27"),
                 PositionRange::List.from_s("5,6:17,21:27,50").invert!(50)
    assert_equal PositionRange::List.from_s("0,5:6,17:21,27:50,55"),
                 PositionRange::List.from_s("5,6:17,21:27,50").invert!(55)

    # empty stuff
    assert_equal PositionRange::List.from_s("0,55"),
                 PositionRange::List.new.invert!(55)
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.invert!(0)

    # dup-alternatives
    p = PositionRange::List.from_s("5,15")
    to_p = PositionRange::List.from_s("0,5:15,#{PositionRange::MaximumSize}")

    assert_equal to_p, p.invert
    refute_equal p, to_p

    assert_equal to_p, p.invert!
    assert_equal p, to_p
  end

  def test_line_up_overlaps
    assert_equal PositionRange::List.from_s("0,2:2,6:2,6:6,8"),
                 PositionRange::List.from_s("2,6:0,8").line_up_overlaps!
    assert_equal PositionRange::List.from_s("1,2:1,2:10,14:14,18:14,18:20,23"),
                 PositionRange::List.from_s("1,2:1,2:10,18:14,18:20,23").line_up_overlaps!

    p = PositionRange::List.new([
                                  PositionRange.new(5, 8, link: :a),
                                  PositionRange.new(0, 15, authorship: 1),
                                  PositionRange.new(10, 30, authorship: :c)
                                ])

    output = PositionRange::List.new([
                                       PositionRange.new(0, 5, authorship: 1),
                                       PositionRange.new(5, 8, link: :a),
                                       PositionRange.new(5, 8, authorship: 1),
                                       PositionRange.new(8, 10, authorship: 1),
                                       PositionRange.new(10, 15, authorship: 1),
                                       PositionRange.new(10, 15, authorship: :c),
                                       PositionRange.new(15, 30, link: :c)
                                     ])

    assert_equal output, p.line_up_overlaps!

    # ender
    p = PositionRange::List.new([
                                  PositionRange.new(28, 38, lo: 1),
                                  PositionRange.new(31, 38, la: 2),
                                  PositionRange.new(33, 38, lu: 3)
                                ])

    output = PositionRange::List.new([
                                       PositionRange.new(28, 31, lo: 1),
                                       PositionRange.new(31, 33, la: 2),
                                       PositionRange.new(31, 33, lo: 1),
                                       PositionRange.new(33, 38, lu: 3),
                                       PositionRange.new(33, 38, la: 2),
                                       PositionRange.new(33, 38, lo: 1)
                                     ])

    assert_equal output, p.line_up_overlaps!

    # middler
    PositionRange::List.new([
                              PositionRange.new(43, 61, lo: 1),
                              PositionRange.new(45, 58, la: 2),
                              PositionRange.new(48, 58, lu: 3)
                            ])

    p = PositionRange::List.from_s("43,61:45,58:48,58")
    output = PositionRange::List.new([
                                       PositionRange.new(43, 45, lo: 1),
                                       PositionRange.new(45, 48, la: 2),
                                       PositionRange.new(45, 48, lo: 1),
                                       PositionRange.new(48, 58, lu: 3),
                                       PositionRange.new(48, 58, la: 2),
                                       PositionRange.new(48, 58, lo: 1),
                                       PositionRange.new(58, 61, lo: 1)
                                     ])

    assert_equal output, p.line_up_overlaps!

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.line_up_overlaps!

    # dup-alternatives
    p = PositionRange::List.from_s("2,6:0,8")
    to_p = PositionRange::List.from_s("0,2:2,6:2,6:6,8")

    assert_equal to_p, p.line_up_overlaps
    refute_equal p, to_p

    assert_equal to_p, p.line_up_overlaps!
    assert_equal p, to_p
  end

  def test_merge_adjacents
    # same pointer attributes
    assert_equal PositionRange::List.from_s("2,8"),
                 PositionRange::List.from_s("2,4:4,8").merge_adjacents!

    assert_equal PositionRange::List.from_s("2,4:6,13"),
                 PositionRange::List.from_s("2,4:6,10:10,13").merge_adjacents!

    assert_equal PositionRange::List.from_s("6,9:2,4:10,13"),
                 PositionRange::List.from_s("6,9:2,4:10,13").merge_adjacents!

    assert_equal PositionRange::List.from_s("1,4"),
                 PositionRange::List.from_s("1,2:2,3:3,4").merge_adjacents!

    # different pointer attributes
    p1 = PositionRange.new(2, 5, link: :a)
    p2 = PositionRange.new(5, 8, link: :b)

    assert_equal PositionRange::List.from_s("2,5:5,8"),
                 PositionRange::List.new([p1, p2]).merge_adjacents!

    assert_equal PositionRange::List.from_s("2,8"),
                 PositionRange::List.new([p1, p2]).merge_adjacents!(ignore_attributes: true)

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.merge_adjacents!

    # dup-alternatives
    p = PositionRange::List.from_s("2,4:4,8")
    to_p = PositionRange::List.from_s("2,8")

    assert_equal to_p, p.merge_adjacents
    refute_equal p, to_p

    assert_equal to_p, p.merge_adjacents!
    assert_equal p, to_p
  end

  def test_translate
    p = PositionRange::List.from_s("10,13:16,18")
    p2 = p.dup

    assert_equal PositionRange::List.from_s("13,16:19,21"),
                 p.translate!(3)
    assert_equal PositionRange::List.from_s("8,11:14,16"),
                 p2.translate!(-2)

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.translate!(5)

    # dup-alternatives
    p = PositionRange::List.from_s("10,13:16,18")
    to_p = PositionRange::List.from_s("13,16:19,21")

    assert_equal to_p, p.translate(3)
    refute_equal p, to_p

    assert_equal to_p, p.translate!(3)
    assert_equal p, to_p
  end

  def test_insert_at_ranges
    # Without skipping
    assert_equal PositionRange::List.from_s("0,10:50,60:15,20"),
                 PositionRange::List.from_s("0,10:15,20").insert_at_ranges!(
                   PositionRange::List.from_s("50,60"),
                   PositionRange::List.from_s("10,20")
                 )

    # With skipping
    assert_equal PositionRange::List.from_s("39,49:100,102:6,7:16,20"),
                 PositionRange::List.from_s("39,49:16,20").insert_at_ranges!(
                   PositionRange::List.from_s("100,102:6,7"),
                   PositionRange::List.from_s("10,12:19,20"),
                   PositionRange::List.from_s("12,19")
                 )

    # with multiple elements in one range to insert at
    assert_equal PositionRange::List.from_s("0,10:35,36:33,34:15,20"),
                 PositionRange::List.from_s("0,10:15,20").insert_at_ranges!(
                   PositionRange::List.from_s("35,36:33,34"),
                   PositionRange::List.from_s("10,12")
                 )

    # with cutting
    assert_equal PositionRange::List.from_s("0,8:50,63:8,10:15,20"),
                 PositionRange::List.from_s("0,10:15,20").insert_at_ranges!(
                   PositionRange::List.from_s("50,63"),
                   PositionRange::List.from_s("8,21")
                 )

    assert_equal PositionRange::List.from_s("0,100:430,480:100,408:500,519"),
                 PositionRange::List.from_s("0,408:500,519").insert_at_ranges!(
                   PositionRange::List.from_s("430,480"),
                   PositionRange::List.from_s("159,209"),
                   PositionRange::List.from_s("100,159")
                 )

    # the cut-bug
    assert_equal PositionRange::List.from_s("0,750:100,150:20,30:150,190:40,50:190,250"),
                 PositionRange::List.from_s("0,750:100,250").insert_at_ranges!(
                   PositionRange::List.from_s("20,30:40,50"),
                   PositionRange::List.from_s("800,810:850,860")
                 )

    # error-case
    assert_equal PositionRange::List.from_s("0,10:50,59:15,20:59,68"),
                 PositionRange::List.from_s("0,10:15,20").insert_at_ranges!(
                   PositionRange::List.from_s("50,68"),
                   PositionRange::List.from_s("11,20:25,34")
                 )

    # dup-alternatives
    p = PositionRange::List.from_s("0,10:15,20")
    to_p = PositionRange::List.from_s("0,10:50,59:15,20")

    assert_equal to_p, p.insert_at_ranges(
      PositionRange::List.from_s("50,59"),
      PositionRange::List.from_s("11,20")
    )
    refute_equal p, to_p

    assert_equal to_p, p.insert_at_ranges!(
      PositionRange::List.from_s("50,59"),
      PositionRange::List.from_s("11,20")
    )
    assert_equal p, to_p
  end

  def test_align_chunks
    # standard case
    assert_equal PositionRange::List.from_s("10,20:50,60:60,70"),
                 PositionRange::List.from_s("10,20:50,70").align_chunks!(
                   PositionRange::List.from_s("20,30:200,210:550,560")
                 )

    # self longer
    assert_equal PositionRange::List.from_s("10,20:50,60:60,70:70,80"),
                 PositionRange::List.from_s("10,20:50,80").align_chunks!(
                   PositionRange::List.from_s("20,30:200,210:550,560")
                 )

    # other longer
    assert_equal PositionRange::List.from_s("10,20:50,60:60,70"),
                 PositionRange::List.from_s("10,20:50,70").align_chunks!(
                   PositionRange::List.from_s("20,30:200,210:550,590")
                 )
  end

  ### Highlevel methods

  def test_translate_to_view
    p = PositionRange::List.from_s("3,5:10,16")
    # basic transition
    assert_equal PositionRange::List.from_s("2,4:9,15"),
                 p.translate_to_view(PositionRange::List.from_s("1,20"))
    # chop off the end
    assert_equal PositionRange::List.from_s("2,4:9,10"),
                 p.translate_to_view(PositionRange::List.from_s("1,11"))
    # chop off first snippet
    assert_equal PositionRange::List.from_s("3,4"),
                 p.translate_to_view(PositionRange::List.from_s("7,11"))
    # two snippets into one
    assert_equal PositionRange::List.from_s("2,7"),
                 p.translate_to_view(PositionRange::List.from_s("1,5:10,13"))
    # last before the first
    assert_equal PositionRange::List.from_s("16,18:3,9"),
                 p.translate_to_view(PositionRange::List.from_s("7,20:0,6"))

    # interrupted
    p = PositionRange::List.from_s("10,20:90,100:20,30")

    assert_equal PositionRange::List.from_s("0,10:70,80:10,20"),
                 p.translate_to_view(PositionRange::List.from_s("10,50:60,100"))

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.translate_to_view(
                   PositionRange::List.from_s("5,8")
                 )
  end

  def test_translate_from_view
    p = PositionRange::List.from_s("3,5:10,16")
    # basic transition
    assert_equal PositionRange::List.from_s("13,15:20,26"),
                 p.translate_from_view(PositionRange::List.from_s("10,30"))
    # different samples
    assert_equal PositionRange::List.from_s("8,10:36,42"),
                 p.translate_from_view(PositionRange::List.from_s("5,12:33,50"))
    # splitting into different abs position-ranges
    assert_equal PositionRange::List.from_s("3,5:35,38:50,53"),
                 p.translate_from_view(PositionRange::List.from_s("0,5:30,38:50,90"))
    # last before the first
    assert_equal PositionRange::List.from_s("203,205:3,9"),
                 p.translate_from_view(PositionRange::List.from_s("200,207:0,30"))

    # swapped
    p = PositionRange::List.from_s("5,6:1,2")

    assert_equal PositionRange::List.from_s("6,7:2,3"),
                 p.translate_from_view(PositionRange::List.from_s("1,8"))
    # interrupted
    p = PositionRange::List.from_s("0,10:70,80:10,20")

    assert_equal PositionRange::List.from_s("10,20:90,100:20,30"),
                 p.translate_from_view(PositionRange::List.from_s("10,50:60,100"))

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.translate_from_view(
                   PositionRange::List.from_s("5,8")
                 )
  end

  def test_stack_adjacent
    assert_equal PositionRange::List.from_s("0,3:3,23"),
                 PositionRange::List.from_s("50,53:10,30").stack_adjacent

    # with space inbetween
    assert_equal PositionRange::List.from_s("0,3:4,24"),
                 PositionRange::List.from_s("50,53:10,30").stack_adjacent(space: 1)
  end

  def test_cluster_overlaps
    p = PositionRange::List.from_s("1,2:1,2:10,18:14,18:20,23")
    output = [
      PositionRange::List.from_s("1,2:1,2"),
      PositionRange::List.from_s("10,14"),
      PositionRange::List.from_s("14,18:14,18"),
      PositionRange::List.from_s("20,23")
    ]

    assert_equal output, p.cluster_overlaps

    # empty
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.cluster_overlaps
  end

  def test_apply_to_string
    p = PositionRange::List.from_s("4,6:8,9:0,2")

    assert_equal "56912", p.apply_to_string("123456789")

    p = PositionRange::List.from_s("0,408:500,520")

    assert_equal "a" * p.range_size, p.apply_to_string("a" * 520)

    # with separator
    p = PositionRange::List.from_s("0,5:5,10")

    assert_equal "aaaaa&bbbbb", p.apply_to_string("aaaaabbbbb", separator: "&")
    assert_equal "aaaaa%&bbbbb", p.apply_to_string("aaaaabbbbb", separator: "%&")

    # empty
    assert_equal "", PositionRange::List.new.apply_to_string("12345")
  end

  ### Edge cases

  def test_parsing_edge_cases
    assert_equal PositionRange::List.new, PositionRange::List.from_s(nil)

    list = PositionRange::List.from_s("1,2:3,4", link: :a)

    assert_equal %i[a a], list.map(&:link)

    ["1,2:", ":1,2", "1,2::3,4", "1,2\n", "1,2;3,4", "a"].each do |invalid|
      assert_raises(ArgumentError, "#{invalid.inspect} should be invalid") do
        PositionRange::List.from_s(invalid)
      end
    end
  end

  def test_to_s_sorts_without_changing_the_list
    list = PositionRange::List.from_s("5,6:1,3")

    assert_equal "1,3:5,6", list.to_s
    assert_equal [PositionRange.new(5, 6), PositionRange.new(1, 3)], list.to_a
    assert_equal list.to_s, PositionRange::List.from_s(list.to_s).to_s
  end

  def test_array_methods_return_lists
    list = PositionRange::List.from_s("5,6:1,3:8,9")

    [list.sort, list.sort_by(&:size), list.select { it.begin > 1 }, list.reject { it.begin > 1 },
     list.reverse, list.uniq, list + list, list[0..1], list[1, 2], list.first(2), list.last(2),
     list.take(1), list.drop(1), list.dup].each do |result|
      assert_instance_of PositionRange::List, result
    end
    assert_equal PositionRange::List.from_s("1,3:5,6:8,9"), list.sort
    assert_equal 3, list.sort.range_size + list.first(0).range_size - 1
    # single elements stay single elements
    assert_instance_of PositionRange, list.first
    assert_instance_of PositionRange, list.last
    assert_instance_of PositionRange, list[1]
    assert_nil list[10]
    assert_nil PositionRange::List.new.first
  end

  def test_index_edge_cases
    list = PositionRange::List.from_s("1,5:7,9")

    assert_equal(1, list.index { it.begin == 7 })
    assert_nil list.index(PositionRange.new(2, 5))
    assert_nil list.index(PositionRange.new(2, 5), dont_ignore_attributes: true)
    assert_equal 1, list.index(PositionRange.new(7, 9), dont_ignore_attributes: true)
  end

  def test_below_and_within_edge_cases
    assert PositionRange::List.new.below?(0)
    assert PositionRange::List.new.within?(PositionRange::List.new)
    refute PositionRange::List.from_s("1,2").within?(PositionRange::List.new)
    # attributes are ignored
    assert PositionRange::List.from_s("1,2", link: :a).within?(PositionRange::List.from_s("0,5", link: :b))
    # adjacent ranges together cover it
    assert PositionRange::List.from_s("2,8").within?(PositionRange::List.from_s("0,5:5,10"))
  end

  def test_substract_edge_cases
    # nothing to subtract (from)
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.substract(PositionRange::List.from_s("1,5"))
    assert_equal PositionRange::List.from_s("1,5"),
                 PositionRange::List.from_s("1,5").substract(PositionRange::List.new)

    # a hole in the middle
    assert_equal PositionRange::List.from_s("0,4:6,10"),
                 PositionRange::List.from_s("0,10").substract(PositionRange::List.from_s("4,6"))

    # multiple holes in the same range
    assert_equal PositionRange::List.from_s("0,1:2,3:4,10"),
                 PositionRange::List.from_s("0,10").substract(PositionRange::List.from_s("1,2:3,4"))

    # completely covered
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("2,4:5,8").substract(PositionRange::List.from_s("0,10"))

    # zero-size ranges are removed when covered
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("3,3").substract(PositionRange::List.from_s("0,10"))

    # order is maintained
    assert_equal [PositionRange.new(20, 25), PositionRange.new(0, 5)],
                 PositionRange::List.from_s("20,30:0,10").substract(PositionRange::List.from_s("5,10:25,30")).to_a

    # only equal attributes are subtracted, unless ignored
    list = PositionRange::List.new([PositionRange.new(0, 10, link: :a), PositionRange.new(0, 10, link: :b)])
    other = PositionRange::List.new([PositionRange.new(5, 10, link: :b)])
    result = list.substract(other)

    assert_equal [PositionRange.new(0, 10), PositionRange.new(0, 5)], result.to_a
    assert_equal %i[a b], result.map(&:link)
    assert_equal PositionRange::List.from_s("0,5:0,5"), list.substract(other, ignore_attributes: true)

    # the other list is left alone, as is the original with the non-bang version
    assert_equal PositionRange::List.from_s("5,10"), other
    assert_equal 2, list.size
    assert_equal 20, list.range_size
  end

  def test_subtract_aliases
    list = PositionRange::List.from_s("0,10")
    other = PositionRange::List.from_s("4,6")

    assert_equal list.substract(other), list.subtract(other)
    assert_equal list.substract(other), list - other
    assert_equal PositionRange::List.from_s("0,4:6,10"), list.subtract!(other)
    assert_equal PositionRange::List.from_s("0,4:6,10"), list
  end

  def test_intersection_keeps_attributes_of_the_receiver
    list = PositionRange::List.new([PositionRange.new(0, 10, link: :a)])
    result = list & PositionRange::List.new([PositionRange.new(5, 20, link: :b)])

    assert_equal PositionRange::List.from_s("5,10"), result
    assert_equal :a, result.first.link
  end

  def test_invert_edge_cases
    assert_equal PositionRange::List.from_s("0,50"), PositionRange::List.new.invert(50)
    assert_equal PositionRange::List.new, PositionRange::List.new.invert(0)
    assert_equal PositionRange::List.new, PositionRange::List.from_s("0,50").invert(50)
    assert_equal PositionRange::List.from_s("0,5:10,50"), PositionRange::List.from_s("5,10").invert(50)
    # unsorted and overlapping-adjacent input
    assert_equal PositionRange::List.from_s("0,5:15,20:30,50"),
                 PositionRange::List.from_s("20,30:5,10:10,15").invert(50)
    # twice is the original (merged and sorted)
    assert_equal PositionRange::List.from_s("5,15:20,30"),
                 PositionRange::List.from_s("20,30:5,10:10,15").invert(50).invert(50)
    # attributes are dropped
    assert_nil PositionRange::List.from_s("5,10", link: :a).invert(50).first.link

    assert_raises(PositionRange::Error) { PositionRange::List.from_s("5,60").invert(50) }
  end

  def test_line_up_overlaps_edge_cases
    assert_equal PositionRange::List.new, PositionRange::List.new.line_up_overlaps
    assert_equal PositionRange::List.from_s("1,5"), PositionRange::List.from_s("1,5").line_up_overlaps

    # three overlapping each other
    assert_equal PositionRange::List.from_s("0,2:2,4:2,4:4,6:4,6:4,6:6,8:6,8:8,10"),
                 PositionRange::List.from_s("0,6:2,8:4,10").line_up_overlaps

    # the combined size never changes
    list = PositionRange::List.from_s("0,10:3,7:5,20:19,22")

    assert_equal list.range_size, list.line_up_overlaps.range_size

    # attributes stay associated with the same positions
    lined_up = PositionRange::List.new([PositionRange.new(3, 7, link: :a),
                                        PositionRange.new(5, 9, link: :b)]).line_up_overlaps

    assert_equal PositionRange::List.from_s("3,5:5,7:5,7:7,9"), lined_up
    assert_equal %i[a a b b], lined_up.map(&:link)
  end

  def test_merge_adjacents_treats_the_list_as_circular
    assert_equal PositionRange::List.from_s("1,7"),
                 PositionRange::List.from_s("4,7:1,4").merge_adjacents!
    assert_equal PositionRange::List.from_s("1,7"), PositionRange::List.from_s("1,7").merge_adjacents
    # zero-size ranges merge into their neighbours
    assert_equal PositionRange::List.from_s("1,4"), PositionRange::List.from_s("1,4:4,4").merge_adjacents
  end

  def test_translate_edge_cases
    list = PositionRange::List.from_s("10,13:16,18", link: :a)

    assert_equal PositionRange::List.from_s("0,3:6,8"), list.translate(-10)
    assert_equal %i[a a], list.translate(5).map(&:link)
    assert_equal list, list.translate(0)
    assert_instance_of PositionRange::List, list.translate!(1)

    assert_raises(PositionRange::Error) { list.translate(-12) }
    assert_raises(ArgumentError) { list.translate(1.5) }
    assert_raises(ArgumentError) { list.translate("1") }
    assert_raises(ArgumentError) { list.translate(nil) }
  end

  def test_insert_at_ranges_edge_cases
    # different sizes
    assert_raises(ArgumentError) do
      PositionRange::List.from_s("0,10").insert_at_ranges(
        PositionRange::List.from_s("100,105"), PositionRange::List.from_s("2,4")
      )
    end

    # non-bang version leaves the list alone
    list = PositionRange::List.from_s("39,49:16,20")

    assert_equal PositionRange::List.from_s("39,49:100,102:6,7:16,20"),
                 list.insert_at_ranges(
                   PositionRange::List.from_s("100,102:6,7"),
                   PositionRange::List.from_s("10,12:19,20"),
                   PositionRange::List.from_s("12,19")
                 ).to_a
    assert_equal PositionRange::List.from_s("16,20:39,49").to_s, list.to_s
    assert_equal 2, list.size

    # at the beginning, and in the middle of a range
    assert_equal [PositionRange.new(50, 52), PositionRange.new(0, 10)],
                 PositionRange::List.from_s("0,10").insert_at_ranges(
                   PositionRange::List.from_s("50,52"), PositionRange::List.from_s("0,2")
                 ).to_a
    assert_equal [PositionRange.new(0, 4), PositionRange.new(50, 52), PositionRange.new(4, 10)],
                 PositionRange::List.from_s("0,10").insert_at_ranges(
                   PositionRange::List.from_s("50,52"), PositionRange::List.from_s("4,6")
                 ).to_a
  end

  def test_view_translations_are_each_others_inverse
    view = PositionRange::List.from_s("10,20:40,50:25,30")
    absolute = PositionRange::List.from_s("12,18:41,45")
    relative = absolute.translate_to_view(view)

    assert_equal PositionRange::List.from_s("2,8:11,15"), relative
    assert_equal absolute, relative.translate_from_view(view)

    # parts outside of the view are dropped
    assert_equal PositionRange::List.from_s("5,10"),
                 PositionRange::List.from_s("15,35").translate_to_view(PositionRange::List.from_s("10,20"))
    assert_equal PositionRange::List.new,
                 PositionRange::List.from_s("15,35").translate_to_view(PositionRange::List.new)
    assert_equal PositionRange::List.new,
                 PositionRange::List.new.translate_from_view(view)
  end

  def test_stack_adjacent_edge_cases
    assert_equal PositionRange::List.new, PositionRange::List.new.stack_adjacent
    assert_instance_of PositionRange::List, PositionRange::List.new.stack_adjacent
    assert_equal PositionRange::List.from_s("0,3:10,30"),
                 PositionRange::List.from_s("50,53:10,30").stack_adjacent(space: 7)
    # attributes are not maintained
    assert_nil PositionRange::List.from_s("50,53", link: :a).stack_adjacent.first.link
  end

  def test_cluster_overlaps_maintains_attributes
    list = PositionRange::List.new([
                                     PositionRange.new(0, 10, link: :a),
                                     PositionRange.new(5, 15, link: :b)
                                   ])
    clusters = list.cluster_overlaps

    assert_equal [
      PositionRange::List.from_s("0,5"),
      PositionRange::List.from_s("5,10:5,10"),
      PositionRange::List.from_s("10,15")
    ], clusters
    assert_equal([[:a], %i[a b], [:b]], clusters.map { |cluster| cluster.map(&:link) })
    assert(clusters.all?(PositionRange::List))
    # the original is left alone
    assert_equal 2, list.size
  end

  def test_apply_to_string_edge_cases
    assert_raises(ArgumentError) { PositionRange::List.from_s("0,6").apply_to_string("12345") }
    assert_equal "12345", PositionRange::List.from_s("0,5").apply_to_string("12345")
    assert_equal "", PositionRange::List.from_s("2,2").apply_to_string("12345")
    assert_equal "1212", PositionRange::List.from_s("0,2:0,2").apply_to_string("12345")
    assert_equal "", PositionRange::List.new.apply_to_string("12345", separator: "&")
  end
end
