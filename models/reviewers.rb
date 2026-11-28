class Reviewers
  def initialize
    @list = []
  end

  # id は読み込んだ順の通し番号で、ページを開いている間だけ有効。
  def find_or_build(email)
    found = @list.find { |reviewer| reviewer.identified_by?(email) }
    if found.nil?
      found = Reviewer.new(@list.size + 1, email)
      @list << found
    end
    found
  end
end
