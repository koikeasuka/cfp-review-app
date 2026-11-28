class Ratings
  RANGE = 'Ratings!A2:E'
  UNRATED = -1.0

  def initialize(spreadsheet)
    @spreadsheet = spreadsheet
    @by_row = {}
  end

  # 列は A タイムスタンプ / B レビュアー / C 対象の行番号 / D 点数 / E コメント。
  # append のみで最新が勝つ。
  def fetch
    rows = fetch_rows
    @by_row = {}
    rows.each do |_timestamp, email, row, score, comment|
      row_number = row.to_s.to_i
      next if row_number == 0

      reviewer = @spreadsheet.reviewers.find_or_build(email.to_s)
      set_latest(row_number, Rating.new(reviewer, score.to_s, comment.to_s))
    end
  end

  def of(row)
    found = @by_row[row]
    found.nil? ? [] : found
  end

  def post(row, score, comment)
    @spreadsheet.post(RANGE, [row.to_s, score, comment])
    set_latest(row, Rating.new(@spreadsheet.current_user, score, comment))
  end

  def by_current_user_for(row)
    of(row).find { |rating| rating.reviewer == @spreadsheet.current_user }
  end

  def rated?(row) = !by_current_user_for(row).nil?

  # 自分が採点するまで他人の点数は見えない。自分の proposal は採点できないので未採点でも見える
  def scores_visible?(proposal) = rated?(proposal.row) || submitted_by_current_user?(proposal)

  def comments_visible?(proposal) = !submitted_by_current_user?(proposal)

  def ratable?(proposal) = !submitted_by_current_user?(proposal)

  def count(row) = scores(row).size

  def average(row)
    list = scores(row)
    return UNRATED if list.empty?

    total(list).fdiv(list.size)
  end

  def standard_deviation(row)
    list = scores(row)
    return UNRATED if list.size < 2

    mean = total(list).fdiv(list.size)
    squared = list.map { |score| (score - mean) * (score - mean) }
    Math.sqrt(total(squared).fdiv(list.size))
  end

  def average_text(row) = to_text(average(row))
  def standard_deviation_text(row) = to_text(standard_deviation(row))

  def scores(row) = of(row).map { |rating| rating.score.to_f }.reject { |score| score <= 0 }

  def to_text(value) = (value == UNRATED ? '' : value.round(1).to_s)

  def total(list) = list.inject(0) { |sum, value| sum + value }

  private

  # 同じ人の評価は、古いものを新しいもので置き換える。
  def set_latest(row, rating)
    list = of(row)
    index = list.index { |existing| existing.reviewer == rating.reviewer }
    if index.nil?
      list << rating
    else
      list[index] = rating
    end
    @by_row[row] = list
  end

  def fetch_rows
    @spreadsheet.fetch(RANGE)
  rescue Spreadsheet::MissingTab
    []
  end

  def submitted_by_current_user?(proposal) = proposal.submitted_by?(@spreadsheet.current_user)
end
