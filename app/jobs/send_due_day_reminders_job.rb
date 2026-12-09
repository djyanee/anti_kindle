# frozen_string_literal: true

# The due-day reminders' daily sweep (ADR 0009): for one day, defaulting to today in Wrocław, each reader with
# books due that day gets one due-day reminder. It reads the borrowings as they stand, so a returned or deleted
# book simply drops out. Production runs it at 08:00 from config/recurring.yml.
#
# A missed day is swept by hand, in production with
#   docker compose exec web bin/rails runner 'SendDueDayRemindersJob.perform_now(Date.new(2027, 1, 5))'
# and in development from `bin/rails console`, not `bin/rails runner`: with the async adapter, a runner can exit
# before the email jobs it enqueued have run, and their emails are lost.
#
# No retries, here or on the email jobs: a retry after a partial send is how duplicates happen (ADR 0010). Every
# reminder of the day is enqueued at once; with many emails, send them in batches (ADR 0009).
class SendDueDayRemindersJob < ApplicationJob
  def perform(day = Time.zone.today)
    Reader.with_books_due_on(day).find_each do |reader|
      ReminderMailer.with(reader:, due_on: day).due_day.deliver_later
    end
  end
end
