require 'js'

class Spreadsheet
  BASE = 'https://sheets.googleapis.com/v4/spreadsheets'

  class Error < StandardError
    attr_reader :status

    def initialize(status, message)
      super(message)
      @status = status
    end
  end

  class MissingTab < Error; end

  attr_reader :session, :reviewers, :proposals, :ratings, :tags, :states, :mails

  def initialize(session, config)
    @session = session
    @config = config
    @reviewers = Reviewers.new
    @proposals = Proposals.new(self)
    @ratings = Ratings.new(self)
    @tags = Tags.new(self)
    @states = States.new(self)
    @mails = MailTexts.new(self)
  end

  def fetch(range)
    status, body = @session.get(values_url(range))
    raise error_for(status, body) unless status == 200

    to_rows(body[:values])
  end

  def post(range, cells)
    append(range, [JS.global.cfpNow.to_s, @session.email] + cells)
  end

  def current_user = @reviewers.find_or_build(@session.email)

  private

  def append(range, row)
    url = "#{values_url(range)}:append?valueInputOption=USER_ENTERED&insertDataOption=INSERT_ROWS"
    status, body = @session.post(url, { values: [row] })
    raise error_for(status, body) unless status == 200
  end

  # タブが無いと Sheets API は 400 を返す。
  def error_for(status, body)
    message = error_message(body)
    status == 400 ? MissingTab.new(status, message) : Error.new(status, message)
  end

  def error_message(body)
    return '' if body.nil?

    error = body[:error]
    return '' if error.nil?

    message = error[:message]
    message.nil? ? '' : message.to_s
  end

  # JS の二次元配列を Ruby の Array<Array<String>> にする。
  # Sheets API は行末の空セルを省くので、行ごとに長さが違う。
  def to_rows(values)
    return [] if values.nil?
    row_count = values[:length].to_s.to_i
    rows = []
    row_index = 0
    while row_index < row_count
      row = values[row_index]
      cells = []
      unless row.nil?
        cell_count = row[:length].to_s.to_i
        cell_index = 0
        while cell_index < cell_count
          value = row[cell_index]
          cells << (value.nil? ? '' : value.to_s)
          cell_index += 1
        end
      end
      rows << cells
      row_index += 1
    end
    rows
  end

  def values_url(range) = "#{BASE}/#{encode(@config.sheet_id)}/values/#{encode(range)}"
  def encode(text) = JS.global.encodeURIComponent(text).to_s
end
