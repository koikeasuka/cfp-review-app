class MailTemplates
  RANGE = 'Mails!A2:C'

  def initialize(spreadsheet)
    @spreadsheet = spreadsheet
    @names = []
    @by_name = {}
  end

  # 列: A 名前 / B 件名 / C 本文
  def fetch
    rows = fetch_rows
    @names = []
    @by_name = {}
    rows.each do |row|
      name = row[0].to_s
      next if name.empty? || @by_name.key?(name)

      @names << name
      @by_name[name] = [row[1].to_s, row[2].to_s]
    end
  end

  attr_reader :names

  def empty? = @names.empty?
  def subject_of(name) = of(name)[0]
  def body_of(name) = of(name)[1]

  private

  def fetch_rows
    @spreadsheet.fetch(RANGE)
  rescue Spreadsheet::MissingTab
    []
  end

  def of(name)
    found = @by_name[name]
    found.nil? ? ['', ''] : found
  end
end
