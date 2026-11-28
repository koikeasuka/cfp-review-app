class Proposals
  RANGE = 'A2:L'
  FIRST_DATA_ROW = 2
  TEST_ROWS = [2, 3, 4, 7].freeze

  def initialize(spreadsheet, list: [])
    @spreadsheet = spreadsheet
    @list = list
  end

  def fetch
    list = []
    @spreadsheet.fetch(RANGE).each_with_index do |cells, index|
      row_number = FIRST_DATA_ROW + index
      list << Proposal.new(row_number, cells) unless TEST_ROWS.include?(row_number)
    end
    @list = list
  end

  def size = @list.size
  def empty? = @list.empty?
  def [](index) = @list[index]
  def each = @list.each { |proposal| yield proposal }
  def each_with_index = @list.each_with_index { |proposal, index| yield proposal, index }

  def index_of(row)
    found = -1
    @list.each_with_index { |proposal, index| found = index if proposal.row == row }
    found
  end

  def matching(speaker, title, format)
    Proposals.new(@spreadsheet, list: @list.select do |proposal|
      matches?(proposal.name, speaker) &&
        matches?(proposal.title, title) &&
        matches?(proposal.format_label, format)
    end)
  end

  def tagged(query, tags)
    return self if query.empty?

    Proposals.new(@spreadsheet, list: @list.select { |proposal| matches?(tags.text(proposal.row), query) })
  end

  def in_state(value, states)
    return self if value.empty?

    Proposals.new(@spreadsheet, list: @list.select { |proposal| states.of(proposal.row) == value })
  end

  def sorted(key, desc, ratings, tags, states)
    Proposals.new(@spreadsheet, list: @list.sort do |left, right|
      order = compare(left, right, key, desc, ratings, tags, states)
      order == 0 ? (left.row <=> right.row) : order
    end)
  end

  def compare(left, right, key, desc, ratings, tags, states)
    case key
    when 'ratings'
      compare_count(left, right, desc, ratings)
    when 'standard_deviation'
      compare_visible(left, right, desc, ratings) do
        ratings.standard_deviation(left.row) <=> ratings.standard_deviation(right.row)
      end
    when 'title'
      flip(left.title <=> right.title, desc)
    when 'speaker'
      flip(left.name <=> right.name, desc)
    when 'format'
      flip(left.format_label <=> right.format_label, desc)
    when 'tags'
      flip(tags.text(left.row) <=> tags.text(right.row), desc)
    when 'state'
      flip(states.order(left.row) <=> states.order(right.row), desc)
    else # score, reset
      compare_visible(left, right, desc, ratings) do
        ratings.average(left.row) <=> ratings.average(right.row)
      end
    end
  end

  def compare_count(left, right, desc, ratings)
    order = flip(ratings.count(left.row) <=> ratings.count(right.row), desc)
    # 人数が同数のときは timestamp 順
    order == 0 ? newest_first(left, right) : order
  end

  def compare_visible(left, right, desc, ratings)
    left_hidden = !ratings.scores_visible?(left)
    right_hidden = !ratings.scores_visible?(right)
    if left_hidden && right_hidden
      newest_first(left, right)
    elsif left_hidden != right_hidden
      flip(left_hidden ? -1 : 1, desc)
    else
      flip(yield, desc)
    end
  end

  def newest_first(left, right) = (right.timestamp <=> left.timestamp)

  def flip(order, desc) = (desc ? -order : order)

  def matches?(text, query)
    return true if query.empty?

    text.downcase.include?(query.downcase)
  end
end
