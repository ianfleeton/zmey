require "rails_helper"
require "fugit"

# Solid Queue loads these tasks in production. Its tables are in the queue
# database, which only exists there, so check the parts it validates directly.
RSpec.describe "config/recurring.yml" do
  tasks = YAML.load_file(Rails.root.join("config/recurring.yml")).fetch("production")

  tasks.each do |key, options|
    describe key do
      it "has a schedule Solid Queue understands" do
        expect(Fugit.parse(options["schedule"], multi: :fail)).to be_an_instance_of(Fugit::Cron)
      end

      if options["class"]
        it "runs a job" do
          expect(options["class"].constantize).to be < ActiveJob::Base
        end
      else
        it "has a command that runs" do
          expect { eval(options.fetch("command")) }.not_to raise_error # standard:disable Security/Eval
        end
      end
    end
  end

  it "sends dispatch and invoice emails" do
    expect(tasks.dig("send_emails", "class")).to eq "SendEmailsJob"
  end
end
