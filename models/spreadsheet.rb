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

  attr_reader :reviewers, :proposals, :ratings, :comments, :tags, :states, :mails

  def initialize(session, config)
    @session = session
    @config = config
    @batch = {}
    @reviewers = Reviewers.new
    @proposals = Proposals.new(self)
    @ratings = Ratings.new(self)
    @comments = Comments.new(self)
    @tags = Tags.new(self)
    @states = States.new(self)
    @mails = MailTemplates.new(self)
  end

  def batch_fetch
    in_batch([Proposals::RANGE, Ratings::RANGE, Comments::RANGE, Tags::RANGE, States::RANGE]) do
      [@proposals, @ratings, @comments, @tags, @states].each { |model| model.fetch }
    end
  end

  def fetch(range)
    if @batch.key?(range)
      @batch[range]
    else
      request(range)
    end
  end

  def post(range, cells)
    append(range, [JS.global.cfpNow.to_s, @session.email] + cells)
  end

  def current_user = @reviewers.find_or_build(@session.email)

  private

  # ranges を1回の通信で読んで @batch に入れる。
  # ブロックの中で呼ばれた fetch は通信せずに @batch からその範囲の行を返す。
  def in_batch(ranges)
    @batch = request_all(ranges)
    yield
  ensure
    @batch = {}
  end

  # values:batchGet は存在しないタブがあると 400 を返す。
  # そのときは空の Hash を返すので fetch がタブごとに通信する。
  # @return [Hash] 範囲 => 行の配列
  def request_all(ranges)
    query = ranges.map { |range| "ranges=#{encode(range)}" }.join('&')
    status, body = @session.get("#{spreadsheet_url}/values:batchGet?#{query}")
    raise error_for(status, body) unless status == 200

    value_ranges = body[:valueRanges]
    rows = {}
    ranges.each_with_index { |range, index| rows[range] = to_rows(value_ranges[index][:values]) }
    rows
  rescue MissingTab
    {}
  end

  def request(range)
    status, body = @session.get(values_url(range))
    raise error_for(status, body) unless status == 200

    to_rows(body[:values])
  end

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

  def values_url(range) = "#{spreadsheet_url}/values/#{encode(range)}"
  def spreadsheet_url = "#{BASE}/#{encode(@config.sheet_id)}"
  def encode(text) = JS.global.encodeURIComponent(text).to_s
end
