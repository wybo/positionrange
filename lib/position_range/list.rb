# frozen_string_literal: true

class PositionRange
  # A list of PositionRanges, on which set operations (addition, subtraction,
  # intersection, inversion) and various translations can be applied.
  class List < Array
    # Check-regexp
    CHECK_POSITION_RANGE_LIST_RE =
      /\A(#{BLOCK_POSITION_RANGE}(:#{BLOCK_POSITION_RANGE})*)?\z/

    ###### Class methods

    # Parses a list of PositionRanges from a string.
    #
    # Syntax:
    # <position range string>[:<position range string>]*
    #
    # Any keyword arguments are passed on as attributes to the PositionRanges
    # created from the string.
    def self.from_s(position_range_list_string, **attributes)
      return new if position_range_list_string.nil?

      unless CHECK_POSITION_RANGE_LIST_RE.match?(position_range_list_string)
        raise ArgumentError, "Invalid position_range_list string given: #{position_range_list_string}"
      end

      new(position_range_list_string.split(":").map { PositionRange.from_s(it, **attributes) })
    end

    # Returns a new PositionRange::List for the provided string, covering it
    # from start to end (the 'string' can also be an array).
    def self.around(string)
      string.empty? ? new : new([PositionRange.new(0, string.size)])
    end

    ###### Methods

    # Array methods that return a new collection: made to return a List
    # rather than a plain Array.
    %i[sort sort_by select filter reject uniq reverse compact take drop
       take_while drop_while rotate shuffle + slice [] first last].each do |name|
      define_method(name) do |*arguments, &block|
        result = super(*arguments, &block)
        result.instance_of?(Array) ? self.class.new(result) : result
      end
    end

    ### Low level methods

    # Returns the combined size of the ranges in this list.
    def range_size = sum(&:size)

    # Returns true if all PositionRanges in this list don't refer to
    # positions bigger than size. Otherwise false.
    #
    # Attributes are ignored.
    def below?(size) = within?(self.class.new([PositionRange.new(0, size)]))

    # Returns true if all PositionRanges in this list fall within the
    # PositionRanges in the given other PositionRange::List
    #
    # Attributes are ignored.
    def within?(other) = substract(other, ignore_attributes: true).empty?

    # Returns the index of the given PositionRange.
    #
    # Options:
    # * <tt>dont_ignore_attributes</tt> - if true, finds the one that also
    #   has equal attributes, defaults to false
    def index(position_range = nil, dont_ignore_attributes: false, &)
      return super(&) if position_range.nil? && block_given?
      return super(position_range) unless dont_ignore_attributes

      super() { position_range == it && position_range.equal_attributes?(it) }
    end

    ### Low level operations

    # Applies an intersection in the sense of Set theory.
    #
    # All PositionRanges and parts of PositionRanges that fall outside the
    # PositionRanges given in the other list are removed.
    #
    # Example:
    # '1,5:7,8:10,12' becomes '2,5:11,12' after limiting to '2,6:11,40'
    def &(other) = substract(other.invert, ignore_attributes: true)

    # Applies a subtraction in the sense of Set theory.
    #
    # See substract
    def -(other) = substract(other)

    # Applies a subtraction in the sense of Set theory.
    #
    # It removes all PositionRanges and parts of PositionRanges that overlap
    # with the PositionRanges given as the other.
    #
    # So for example:
    # '1,5:7,9:11,12' becomes '1,4:7,8:11,12' after subtracting '4,6:8,9'
    #
    # Only subtracts PositionRanges if all their attributes (except for
    # first and last) are the same, unless ignore_attributes is specified.
    #
    # Options:
    # * <tt>ignore_attributes</tt> - Ignores attributes
    def substract!(other, ignore_attributes: false)
      return self if empty? || other.empty?

      sorted_self = sort
      last_i = 0
      other.sort.merge_adjacents!.each do |p_r|
        i = last_i
        i += 1 while sorted_self[i] && sorted_self[i].end < p_r.begin
        last_i = i
        while sorted_self[i] && sorted_self[i].begin < p_r.end
          current = sorted_self[i]
          unless ignore_attributes || current.equal_attributes?(p_r)
            i += 1
            next
          end

          self_i = index(current, dont_ignore_attributes: !ignore_attributes)
          if current.begin < p_r.begin
            # split it, the second part is handled in the next iteration
            first_part = current.new_dup(current.begin, p_r.begin)
            second_part = current.new_dup(p_r.begin, current.end)
            sorted_self[i] = self[self_i] = first_part
            sorted_self.insert(i + 1, second_part)
            insert(self_i + 1, second_part)
            i += 1
          elsif current.end <= p_r.end
            sorted_self.delete_at(i)
            delete_at(self_i)
          else
            sorted_self[i] = self[self_i] = current.new_dup(p_r.end, current.end)
          end
        end
      end
      self
    end
    alias subtract! substract!

    # Subtraction returning a new list.
    #
    # See substract!
    def substract(other, **) = dup.substract!(other, **)
    alias subtract substract

    # Deletes the position_range that is specified.
    def delete!(p_r) = substract!(self.class.new([p_r]))

    # Deletion returning a new list.
    #
    # See delete!
    def delete(p_r) = substract(self.class.new([p_r]))

    # Results in all positions being included, being excluded now, and all
    # positions that were excluded, being included now, up to the range
    # below maximum_size.
    #
    # NOTE: new ranges are created as PositionRanges without attributes, as
    # those are meaningless for inverted lists of ranges.
    #
    # NOTE: Also that self is sorted.
    def invert!(maximum_size = PositionRange::MAXIMUM_SIZE)
      if empty?
        push(PositionRange.new(0, maximum_size)) if maximum_size.positive?
        return self
      end

      # sorts and prevents problems with adjacent ranges
      sort!.merge_adjacents!
      if last.end > maximum_size
        raise PositionRange::Error.new(last.begin, last.end), "PositionRange larger than the maximum"
      end

      start_point = 0
      if first.begin.positive?
        insert(0, PositionRange.new(0, first.begin))
        start_point = 1
      end
      (start_point...(size - 1)).each do |i|
        self[i] = PositionRange.new(self[i].end, self[i + 1].begin)
      end
      if last.end < maximum_size - 1
        self[-1] = PositionRange.new(last.end, maximum_size)
      else
        delete_at(-1)
      end
      self
    end

    # Inversion returning a new list.
    #
    # See invert!
    def invert(maximum_size = PositionRange::MAXIMUM_SIZE) = dup.invert!(maximum_size)

    # Makes sure that there are no overlapping borders between
    # PositionRanges.
    #
    # The guaranteed situation after calling this method:
    # * Multiple PositionRanges can refer to the same ranges, but if they do
    #   they will have the same begin and end position.
    # * All positions associated with an object (through an attribute) will
    #   still be associated with that same object, but possibly through a
    #   different or a new PositionRange.
    #
    # Example:
    # '3,7->a:5,9->b' lined up will be '3,5->a:5,7->a:5,7->b:7,9->b'
    #
    # Where the ->X indicates an association with object X
    def line_up_overlaps!
      # NOTE: that the sorting and the merging assure that the PositionRanges
      # are always sorted by begin-position AND size (short to long).
      sort!.merge_adjacents!
      i = 0
      while i < size - 1
        current = self[i]
        following = self[i + 1]
        if current.end > following.begin
          # found an overlap
          if current.begin != following.begin
            # the beginnings are not lined up, so align them
            insert(i + 1, current.new_dup(following.begin, current.end))
            self[i] = current.new_dup(current.begin, following.begin)
            i = -1
            sort! # restart in case more than 1 overlap
          elsif current.end != following.end
            # the beginnings are already lined up, now do the ends
            if current.end < following.end
              # the current one is the shortest, so its end is used
              insert(i + 2, following.new_dup(current.end, following.end))
              self[i + 1] = following.new_dup(following.begin, current.end)
            else
              # the following one is the shortest, so its end is used
              insert(i + 2, current.new_dup(following.end, current.end))
              self[i] = current.new_dup(current.begin, following.end)
            end
            i = -1
            sort! # restart in case more than 1 overlap
          end
        end
        i += 1
      end
      self
    end

    # Lining up overlaps returning a new list.
    #
    # See line_up_overlaps!
    def line_up_overlaps = dup.line_up_overlaps!

    # Simplifies the PositionRange::List by merging adjacent PositionRanges.
    #
    # Example:
    # 1,4:4,7:10,11 => 1,7:10,11
    #
    # Only merges adjacent PositionRanges if all their attributes (except
    # for first and last) are the same, unless ignore_attributes is
    # specified.
    #
    # NOTE: the list is treated as circular: the last and the first
    # PositionRange are merged too if they are adjacent.
    def merge_adjacents!(ignore_attributes: false)
      return self if size < 2

      i = 0
      while i < size
        previous = self[i - 1]
        current = self[i]
        if previous.end == current.begin &&
           (ignore_attributes || previous.equal_attributes?(current))
          self[i - 1] = previous.new_dup(previous.begin, current.end)
          delete_at(i)
        else
          i += 1
        end
      end
      self
    end

    # Merging adjacents returning a new list.
    #
    # See merge_adjacents!
    def merge_adjacents(**) = dup.merge_adjacents!(**)

    # Translates the PositionRange::List in space, along the given vector.
    def translate!(integer)
      unless integer.is_a?(Integer)
        raise ArgumentError, "Tried to translate a PositionRange::List with a non-integer"
      end

      map! { it.new_dup(it.begin + integer, it.end + integer) }
    end

    # Translation returning a new list.
    #
    # See translate!
    def translate(integer) = dup.translate!(integer)

    # The ranges_to_insert are inserted at the ranges_at_which_to_insert of
    # this list, counted in range_size from its beginning, and interluded
    # with ranges_to_skip.
    #
    # So PositionRange::List.from_s('39,49:16,20').insert_at_ranges!(
    #     PositionRange::List.from_s('100,102:6,7'),
    #     PositionRange::List.from_s('10,12:19,20'),
    #     PositionRange::List.from_s('12,19'))
    #
    # will result in:
    # PositionRange::List.from_s('39,49:100,102:6,7:16,20')
    def insert_at_ranges!(ranges_to_insert, ranges_at_which_to_insert, ranges_to_skip = [])
      if ranges_to_insert.range_size != ranges_at_which_to_insert.range_size
        raise ArgumentError, "Ranges to insert, and at which to insert are of different " \
                             "range_sizes: #{ranges_to_insert}, #{ranges_at_which_to_insert}"
      end

      ranges_to_insert.align_chunks!(ranges_at_which_to_insert)
      ranges_at_which_to_insert.align_chunks!(ranges_to_insert)

      ranges_at_which_to_insert.each { it.action = :ins }
      ranges_to_act = ranges_at_which_to_insert.concat(ranges_to_skip).sort!

      i = -1
      self_p = 0
      ins_p = 0
      ranges_to_act.each do |p_r|
        while self_p < p_r.begin - 1
          i += 1
          self_p += self[i].size
        end
        if self_p > p_r.begin
          copy = self[i]
          cut = copy.end + p_r.begin - self_p
          self[i] = copy.new_dup(copy.begin, cut)
          insert(i + 1, copy.new_dup(cut, copy.end))
          self_p = p_r.begin
        end
        if p_r.action == :ins
          inner_p = 0
          while inner_p < p_r.size
            insert(i + 1, ranges_to_insert[ins_p])
            inner_p += ranges_to_insert[ins_p].size
            i += 1
            ins_p += 1
          end
        end
        self_p += p_r.size
      end
      self
    end

    # Inserting at ranges returning a new list.
    #
    # See insert_at_ranges!
    def insert_at_ranges(ranges_to_insert, ranges_at_which_to_insert, ranges_to_skip = [])
      dup.insert_at_ranges!(ranges_to_insert, ranges_at_which_to_insert, ranges_to_skip)
    end

    # Ensures that the other list and this list don't have any overlapping
    # chunks, considering their size.
    #
    # So PositionRange::List.from_s('10,20:50,70').align_chunks!(
    #     PositionRange::List.from_s('20,30:200,210:550,560'))
    #
    # will result in:
    # PositionRange::List.from_s('10,20:50,60:60,70')
    def align_chunks!(other_ranges)
      self_p = 0
      other_p = 0
      other_ranges.each_with_index do |p_r, i|
        current = self[i] or return self

        other_p += p_r.size
        self_p += current.size
        next unless self_p > other_p

        cut = current.begin + p_r.size
        self[i] = current.new_dup(current.begin, cut)
        insert(i + 1, current.new_dup(cut, current.end))
        self_p = other_p
      end
      self
    end

    ### Highlevel methods

    # Translates the PositionRange::List into the relative space defined by
    # the view_position_range_list
    def translate_to_view(view_position_range_list)
      translate_through_view(view_position_range_list) do |snippet_p_r, view_p|
        [snippet_p_r, view_p - snippet_p_r.begin]
      end
    end

    # Translates the PositionRange::List into absolute space
    def translate_from_view(view_position_range_list)
      translate_through_view(view_position_range_list) do |snippet_p_r, view_p|
        [PositionRange.new(view_p, view_p + snippet_p_r.size), snippet_p_r.begin - view_p]
      end
    end

    # Stacks the PositionRanges in the List adjacent in a new
    # PositionRange::List, while maintaining their size.
    #
    # So PositionRange::List.from_s('50,53:11,30').stack_adjacent
    # returns: PositionRange::List.from_s('0,3:3,22')
    #
    # Options:
    # * <tt>space</tt> - The space to leave inbetween
    def stack_adjacent(space: 0)
      position = 0
      self.class.new(map do |p_r|
        stacked = PositionRange.new(position, position + p_r.size)
        position += p_r.size + space
        stacked
      end)
    end

    # Adds all items to a cluster-array, where overlapping PositionRanges are
    # added to the same cluster.
    #
    # So PositionRange::List.from_s('1,2:1,2:10,18:14,18').cluster_overlaps
    # will get you a cluster array equal to the following:
    #
    # [PositionRange::List.from_s('1,2:1,2'),
    #  PositionRange::List.from_s('10,14'),
    #  PositionRange::List.from_s('14,18:14,18')]
    #
    # Except that the attributes are of course maintained
    def cluster_overlaps
      return dup if empty?

      line_up_overlaps.chunk_while { |a, b| a == b }.map { self.class.new(it) }
    end

    # Returns a new string containing only the parts of the old string
    # designated by position_ranges.
    #
    # Appends the string[position_range] in the order in which they are
    # found in this list.
    #
    # Options:
    # * <tt>separator</tt> - The string to insert between the parts
    def apply_to_string(string, separator: "")
      map do |p_r|
        raise ArgumentError, "End-range bigger than string" if p_r.end > string.size

        string[p_r]
      end.join(separator)
    end

    ### Parsing methods

    # Turns a PositionRange::List into a string, keeping the order of the
    # ranges (as that order has meaning, see apply_to_string)
    def to_s = join(":")

    private

    # Helper for translate_to_view and translate_from_view.
    #
    # Yields each snippet of the view and its position in the view, and
    # expects a PositionRange to limit to, and a vector to translate along.
    def translate_through_view(view_position_range_list)
      translated = self.class.new
      each do |p_r|
        view_p = 0
        p_r_list = self.class.new([p_r])
        view_position_range_list.each do |snippet_p_r|
          limit, vector = yield(snippet_p_r, view_p)
          translated.concat((p_r_list & self.class.new([limit])).translate!(vector))
          view_p += snippet_p_r.size
        end
      end
      translated.merge_adjacents!
    end
  end
end
