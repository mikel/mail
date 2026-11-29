# encoding: utf-8
# frozen_string_literal: true
require 'spec_helper'

RSpec.describe "field caches after mutation" do
  it "rereads a content type after value= replaces it" do
    field = Mail::ContentTypeField.new("text/plain; charset=utf-8")
    field.main_type
    field.parameters
    field.filename

    field.value = "image/png; name=pic.png"

    expect(field.main_type).to eq "image"
    expect(field.sub_type).to eq "png"
    expect(field.parameters["name"]).to eq "pic.png"
    expect(field.filename).to eq "pic.png"
    expect(field.decoded).to include("image/png")
  end

  it "still accepts an array of type, subtype, and parameters" do
    field = Mail::ContentTypeField.new(["text", "html", { "charset" => "UTF-8" }])
    expect(field.content_type).to eq "text/html"
    expect(field.parameters["charset"]).to eq "UTF-8"
  end

  it "rereads a content disposition filename after value=" do
    field = Mail::ContentDispositionField.new("attachment; filename=old.txt")
    field.filename
    field.value = "attachment; filename=new.txt"
    expect(field.filename).to eq "new.txt"
  end

  it "rereads a received date after value=" do
    field = Mail::ReceivedField.new("from mx.example.com by mail.example.com; Fri, 21 Nov 1997 09:55:06 -0600")
    field.date_time
    field.value = "from other.example.com by mail.example.com; Mon, 24 Dec 2007 10:03:47 +1100"
    fresh = Mail::ReceivedField.new("from other.example.com by mail.example.com; Mon, 24 Dec 2007 10:03:47 +1100")
    expect(field.date_time).to eq fresh.date_time
  end

  it "rereads a parsed display name but keeps one assigned directly" do
    parsed = Mail::Address.new("Alice <a@example.com>")
    parsed.display_name
    parsed.address = "Bob <b@example.com>"
    expect(parsed.display_name).to eq "Bob"
    expect(parsed.format).to eq "Bob <b@example.com>"

    explicit = Mail::Address.new("a@example.com")
    explicit.display_name = "Kept"
    explicit.address = "b@example.com"
    expect(explicit.display_name).to eq "Kept"
    expect(explicit.format).to eq "Kept <b@example.com>"
  end

  it "rereads comments after the address changes" do
    changed = Mail::Address.new("a@example.com (Hello)")
    changed.format
    changed.address = "b@example.com (Goodbye)"
    fresh = Mail::Address.new("b@example.com (Goodbye)")
    expect(changed.format).to eq fresh.format
  end

  it "does not share content type parameters between a message and its duplicate" do
    message = Mail.new
    message.content_type = "text/plain; charset=utf-8"
    copy = message.dup

    copy.content_type_parameters["charset"] = "iso-8859-1"

    expect(message.content_type_parameters["charset"]).to eq "utf-8"
    expect(copy.content_type_parameters["charset"]).to eq "iso-8859-1"
    expect(message.content_type_parameters).not_to equal(copy.content_type_parameters)
  end
end
