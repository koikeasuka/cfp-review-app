class Spreadsheet
  class Error < StandardError
    attr_reader :status

    def initialize(status, message)
      super(message)
      @status = status
    end
  end

  class MissingTab < Error; end

  def initialize(session, config)
    @session = session
    @config = config
  end

  def fetch(range)
    status, body = SheetsClient.get_values(@session.token, @config.sheet_id, range)
    raise error_for(status, body) unless status == 200

    SheetsClient.to_rows(body[:values])
  end

  def post(range, cells)
    status, body = SheetsClient.append(@session.token, @config.sheet_id, range, cells)
    raise error_for(status, body) unless status == 200
  end

  private

  # タブが無いと Sheets API は 400 を返す。
  def error_for(status, body)
    message = SheetsClient.error_message(body)
    status == 400 ? MissingTab.new(status, message) : Error.new(status, message)
  end
end
