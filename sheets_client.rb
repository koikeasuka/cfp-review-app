require 'js'

# Sheets API v4 の薄いクライアント。
module SheetsClient
  BASE = 'https://sheets.googleapis.com/v4/spreadsheets'

  class << self
    def enc(s)
      JS.global.encodeURIComponent(s).to_s
    end

    def get_values(session, sheet_id, range)
      session.get("#{BASE}/#{enc(sheet_id)}/values/#{enc(range)}")
    end

    def append(session, sheet_id, range, cells)
      url = "#{BASE}/#{enc(sheet_id)}/values/#{enc(range)}:append" \
            '?valueInputOption=USER_ENTERED&insertDataOption=INSERT_ROWS'
      session.post(url, { values: [cells] })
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

    def error_message(body)
      return '' if body.nil?

      error = body[:error]
      return '' if error.nil?

      message = error[:message]
      message.nil? ? '' : message.to_s
    end
  end
end
