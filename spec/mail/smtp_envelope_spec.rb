# frozen_string_literal: true
require 'spec_helper'
require 'mail/smtp_envelope'

RSpec.describe Mail::SmtpEnvelope do
  def envelope_for(to)
    mail = Mail.new
    mail.from = "sender@example.com"
    mail.to = "recipient@example.com"
    mail.smtp_envelope_to = to
    described_class.new(mail)
  end

  it "keeps a list of recipient addresses" do
    envelope = envelope_for(["one@example.com", "two@example.com"])
    expect(envelope.to).to eq ["one@example.com", "two@example.com"]
  end

  it "rejects a nil recipient instead of calling bytesize" do
    expect { envelope_for([nil]) }.to raise_error(ArgumentError, "SMTP To address may not be blank: nil")
  end

  it "rejects a nil recipient mixed with a real address" do
    expect { envelope_for(["one@example.com", nil]) }.to raise_error(ArgumentError, "SMTP To address may not be blank: nil")
  end

  it "rejects a blank recipient string" do
    expect { envelope_for([""]) }.to raise_error(ArgumentError, 'SMTP To address may not be blank: ""')
  end
end
