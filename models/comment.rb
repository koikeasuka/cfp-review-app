class Comment
  attr_reader :reviewer, :body

  def initialize(reviewer, body)
    @reviewer = reviewer
    @body = body
  end
end
