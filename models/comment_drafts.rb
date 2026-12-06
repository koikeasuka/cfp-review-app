class CommentDrafts
  PREFIX = 'cfp_comment_draft'

  def initialize(storage, config)
    @storage = storage
    @config = config
  end

  def read(row) = @storage.getItem(key(row)).to_s

  def write(row, body)
    body.empty? ? clear(row) : @storage.setItem(key(row), body)
  end

  def clear(row) = @storage.removeItem(key(row))

  private

  def key(row) = "#{PREFIX}_#{@config.sheet_id}_#{row}"
end
