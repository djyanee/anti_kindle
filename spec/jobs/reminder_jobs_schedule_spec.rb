# frozen_string_literal: true

require "rails_helper"

# The one test of configuration in the reminders: a mistake in the schedule shows only as reminders that never
# arrive, so the production entries of config/recurring.yml are loaded as Solid Queue loads them and checked here.
RSpec.describe "The reminder jobs' schedule in production, from config/recurring.yml" do # rubocop:disable RSpec/DescribeClass
  let(:tasks) do
    config = ActiveSupport::ConfigurationFile.parse(Rails.root.join("config/recurring.yml")).deep_symbolize_keys
    config.fetch(:production).map do |key, options|
      SolidQueue::RecurringTask.from_configuration(key, **options, static: true)
    end
  end

  %w(SendDueSoonRemindersJob SendDueDayRemindersJob).each do |job|
    describe job do
      let(:sweep) { tasks.find { |task| task.class_name == job } }

      def next_run_after(time)
        sweep.next_time_after(Time.zone.parse(time)).in_time_zone.iso8601
      end

      it "has a valid entry that runs it with no day, so that it sweeps today" do
        expect(sweep).to be_valid
        expect(sweep.arguments).to eq([])
      end

      it "sweeps at 08:00 in Wrocław" do
        expect(next_run_after("2027-01-05 07:59")).to eq("2027-01-05T08:00:00+01:00")
        expect(next_run_after("2027-01-05 08:01")).to eq("2027-01-06T08:00:00+01:00")
      end

      # Warsaw moves to summer time on 28 March 2027 and back on 31 October 2027.
      it "stays at 08:00 in Wrocław across both clock changes" do
        expect(next_run_after("2027-03-27 08:01")).to eq("2027-03-28T08:00:00+02:00")
        expect(next_run_after("2027-10-30 08:01")).to eq("2027-10-31T08:00:00+01:00")
      end
    end
  end
end
