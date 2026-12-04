class Comments
  RANGE = 'Comments!A2:D'

  def initialize(spreadsheet)
    @spreadsheet = spreadsheet
    @by_row = {}
  end

  # 列は A タイムスタンプ / B レビュアー / C 対象の行番号 / D コメント。
  # append のみで、1人が何件でも書ける。
  def fetch
    rows = fetch_rows
    @by_row = {}
    rows.each do |_timestamp, email, row, body|
      row_number = row.to_s.to_i
      next if row_number == 0 || body.to_s.empty?

      reviewer = @spreadsheet.reviewers.find_or_build(email.to_s)
      add(row_number, Comment.new(reviewer, body.to_s))
    end
  end

  def of(row)
    found = @by_row[row]
    found.nil? ? [] : found
  end

  def post(row, body)
    @spreadsheet.post(RANGE, [row.to_s, body])
    add(row, Comment.new(@spreadsheet.current_user, body))
  end

  # 自分の proposal のコメントは見えない。採点するまでは自分のコメントだけ見える
  def visible_for(proposal, ratings)
    return [] unless ratings.ratable?(proposal)

    list = of(proposal.row)
    return list if ratings.rated?(proposal.row)

    list.select { |comment| comment.reviewer == @spreadsheet.current_user }
  end

  private

  def add(row, comment)
    @by_row[row] = of(row) + [comment]
  end

  def fetch_rows
    @spreadsheet.fetch(RANGE)
  rescue Spreadsheet::MissingTab
    []
  end
end
