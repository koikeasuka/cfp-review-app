require 'js'

class Http
  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def get(url, headers)
    request(url, { 'method' => 'GET', 'headers' => headers })
  end

  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def post(url, headers, body)
    request(url,
      {
        'method' => 'POST',
        'headers' => headers.merge({ 'Content-Type' => 'application/json' }),
        'body' => JSON.generate(body),
      }
    )
  end

  private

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
