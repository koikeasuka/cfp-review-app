class Rating
  attr_reader :reviewer, :score

  def initialize(reviewer, score)
    @reviewer = reviewer
    @score = score
  end
end
