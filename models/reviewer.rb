class Reviewer
  attr_reader :id

  def initialize(id, email)
    @id = id
    @email = email
  end

  def name = @email.split('@')[0].to_s

  def identified_by?(email) = @email.downcase == email.downcase

  def ==(other) = id == other.id
end
