class Session
  USERINFO = 'https://www.googleapis.com/oauth2/v3/userinfo'

  attr_reader :email

  def initialize
    @http = Http.new
    @token = ''
    @email = ''
  end

  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def get(url) = @http.get(url, headers)

  # @return [Array] [status, body]。body は JS::Object か nil。例外は投げない。
  def post(url, body) = @http.post(url, headers, body)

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

  def headers = { 'Authorization' => "Bearer #{@token}" }
end
