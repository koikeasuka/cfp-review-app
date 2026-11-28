class Reviewers
  def initialize
    @by_email = {}
  end

  # id は読み込んだ順の通し番号で、ページを開いている間だけ有効。
  def find_or_build(email)
    key = email.downcase
    @by_email[key] = Reviewer.new(@by_email.size + 1, email.split('@')[0].to_s) if @by_email[key].nil?
    @by_email[key]
  end
end
