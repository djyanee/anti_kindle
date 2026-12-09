# frozen_string_literal: true

# For the reminder jobs' specs: a sweep is observed by the emails it sends, who gets one and of which kind, told
# apart by the subject.
module ReminderJobHelpers
  # A borrowing made at the given time in Wrocław.
  def borrow(reader, at:)
    create(:borrowing, reader:, borrowed_at: Time.zone.parse(at))
  end

  def sweep(*day)
    perform_enqueued_jobs { described_class.perform_now(*day) }
  end

  def sent
    ActionMailer::Base.deliveries.map { |mail| [mail.to, mail.subject] }
  end
end

RSpec.configure do |config|
  config.include ReminderJobHelpers, type: :job
end
