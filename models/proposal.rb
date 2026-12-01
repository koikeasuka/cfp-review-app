class Proposal
  attr_reader :row, :timestamp, :email, :name, :title, :abstract, :details, :pitch

  # cells は A列から順に並んだ文字列の配列。row はシート上の行番号。
  # 回答シートの列（Googleフォームの項目順。1行目はヘッダなので2行目から）:
  #
  #   A Timestamp       E 概要
  #   B Email address   F 詳細
  #   C 発表者名        G ピッチ
  #   D 発表タイトル
  def initialize(row, cells)
    @row = row
    @timestamp = at(cells, 0)
    @email     = at(cells, 1)
    @name      = at(cells, 2)
    @title     = at(cells, 3)
    @abstract  = at(cells, 4)
    @details   = at(cells, 5)
    @pitch     = at(cells, 6)
  end

  def at(cells, i)
    value = cells[i]
    value.nil? ? '' : value
  end

  def submitted_by?(reviewer) = reviewer.identified_by?(@email)
end
