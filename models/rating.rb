class Rating
  attr_reader :reviewer, :score, :comment

  def initialize(reviewer, score, comment)
    @reviewer = reviewer
    @score = score
    @comment = comment
  end
end
