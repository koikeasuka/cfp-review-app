require 'js'

class Session
  USERINFO = 'https://www.googleapis.com/oauth2/v3/userinfo'

  attr_reader :email

  def initialize
    @token = ''
    @email = ''
  end

  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def get(url)
    request(url, { 'method' => 'GET', 'headers' => { 'Authorization' => authorization } })
  end

  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def post(url, body)
    request(url,
      {
        'method' => 'POST',
        'headers' => {
          'Authorization' => authorization,
          'Content-Type' => 'application/json',
        },
        'body' => JSON.generate(body),
      }
    )
  end

  def identify
    status, body = get(USERINFO)
    value = status == 200 && body ? body[:email] : nil
    @email = value.nil? ? '' : value.to_s
  end

  def token=(value)
    @token = value.to_s
  end

  def signed_in? = !@token.empty?
  def identified? = !@email.empty?

  private

  def authorization = "Bearer #{@token}"

  # fetch はブロック必須で、ブロックは呼び出しの後続行より先に走る。
  # fetch の第2引数は Ruby の Hash で渡す。JS オブジェクトを渡すと
  # picoruby が JSON に変換できず TypeError になり、なおかつ Ruby のタスクが
  # 戻ってこなくなる（ブラウザごと固まる）。
  def request(url, options)
    out = nil
    JS.global.fetch(url, options) do |resp|
      status = resp[:status].to_s.to_i
      body = nil
      begin
        body = resp.json.await
      rescue
        body = nil
      end
      out = [status, body]
    end
    out.nil? ? [0, nil] : out
  end
end
