class MailDraft
  STATES = [States::ACCEPTED, States::REJECTED].freeze

  def initialize(subject, body, proposal)
    @subject = subject
    @body = body
    @proposal = proposal
  end

  def subject = fill(@subject)

  def body = fill(@body)

  def fill(text) = text.gsub(/\{Title:\}/) { @proposal.title }
end
