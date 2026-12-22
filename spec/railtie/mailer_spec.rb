# frozen_string_literal: true

require "rails"
require "resend"
require "resend/railtie"
require "spec_helper"
require "action_mailer"
require "pry-byebug"

ActionMailer::Base.raise_delivery_errors = true
ActionMailer::Base.delivery_method = :test

class TestMailer < ActionMailer::Base
  default from: "test@example.com"

  def html_text_msg(to, subject)
    headers = {
      "X-Entity-Ref-ID": "123",
    }
    mail(to: to, subject: subject, headers: headers) do |format|
      format.html { render html: "<p>HTML!</p>".html_safe }
      format.text { render plain: "text" }
    end
  end

  def text_only(to, subject)
    mail(to: to, subject: subject) do |format|
      format.text { render plain: "text" }
    end
  end

  def html_only(to, subject)
    mail(to: to, subject: subject) do |format|
      format.html { render html: "<p>HTML!</p>".html_safe }
    end
  end

  def with_headers_method(to, subject)
    headers["X-Entity-Ref-ID"] = "123"
    mail(to: to, subject: subject) do |format|
      format.text { render plain: "txt" }
      format.html { render html: "<p>html</p>".html_safe }
    end
  end

  def with_overwritten_headers(to, subject)
    headers["X-Entity-Ref-ID"] = "123"
    mail(to: to, subject: subject, headers: {"X-Entity-Ref-ID": "overwritten"}) do |format|
      format.text { render plain: "txt" }
      format.html { render html: "<p>html</p>".html_safe }
    end
  end

  def with_nil_header_values(to, subject)
    headers["X-Entity-Ref-ID"] = nil
    mail(to: to, subject: subject, headers: {
      "custom-header1": nil,
      "custom-header2": "v2"
    }) do |format|
      format.text { render plain: "txt" }
      format.html { render html: "<p>html</p>".html_safe }
    end
  end

  def with_attachment(to, subject)
    attachments['invoice.pdf'] = {
      :content => File.read('resources/invoice.pdf'),
      :mime_type => 'application/pdf',
    }
    mail(to: to, subject: subject) do |format|
      format.text { render plain: "txt" }
      format.html { render html: "<p>html</p>".html_safe }
    end
  end

  def with_custom_mime_type_attachment(to, subject)
    attachments['invite.ics'] = {
      :content => "BEGIN:VCALENDAR\r\nEND:VCALENDAR\r\n",
      :mime_type => 'text/calendar',
    }
    mail(to: to, subject: subject) do |format|
      format.text { render plain: "txt" }
    end
  end

  def with_inline_attachment(to, subject)
    attachments.inline['logo.png'] = {
      :content => File.read('resources/logo.png'),
      :mime_type => 'image/png',
    }
    mail(to: to, subject: subject) do |format|
      format.text { render plain: "txt" }
      format.html { render html: '<p>html with inline image: <img src="cid:logo.png"></p>'.html_safe }
    end
  end

  def with_options_hash
    headers = {
      "X-Entity-Ref-ID": "123",
    }
    options = {
      idempotency_key: "123",
      ignored_key: "ignored",
    }
    mail(to: "to", subject: "subj", headers: headers, options: options) do |format|
      format.text { render plain: "text" }
    end
  end
end

class TestMailerWithDisplayName < TestMailer
  default from: "Test <test@example.com>"
end

RSpec.describe "Resend::Mailer" do
  before do
    @mailer = Resend::Mailer.new({ api_key: "123" })
  end

  it "properly creates a message body" do
    message = TestMailer.html_text_msg("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql("<p>HTML!</p>")
    expect(body[:text]).to eql("text")
    expect(body[:headers]["X-Entity-Ref-ID"]).to eql("123")
  end

  it "properly creates a html only msg" do
    message = TestMailer.html_only("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql("<p>HTML!</p>")
    expect(body[:text]).to be nil
  end

  it "properly creates options hash" do
    message = TestMailer.with_options_hash
    options = @mailer.get_options(message)
    expect(options[:idempotency_key]).to eql("123")
    expect(options[:ignored_key]).to be nil
    expect(options.keys).to match_array([:idempotency_key])
  end

  it "properly creates a text only msg" do
    message = TestMailer.text_only("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to be nil
    expect(body[:text]).to eql("text")
  end

  it "properly creates a html text with attachments msg" do
    message = TestMailer.with_attachment("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql("<p>html</p>")
    expect(body[:text]).to eql("txt")
    expect(body[:attachments].length).to eql(1)
    expect(body[:attachments].first[:filename]).to eql("invoice.pdf")
    expect(body[:attachments].first[:content].length > 0).to be true
    expect(body[:attachments].first[:content_type]).to eql("application/pdf")
    expect(body[:attachments].first[:content_id]).to be_nil
  end

  it "passes attachment mime_type as content_type" do
    message = TestMailer.with_custom_mime_type_attachment("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:attachments].length).to eql(1)
    expect(body[:attachments].first[:filename]).to eql("invite.ics")
    expect(body[:attachments].first[:content_type]).to eql("text/calendar")
  end

  it "properly creates a html text with inline attachments msg" do
    message = TestMailer.with_inline_attachment("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql('<p>html with inline image: <img src="cid:logo.png"></p>')
    expect(body[:text]).to eql("txt")
    expect(body[:attachments].length).to eql(1)
    expect(body[:attachments].first[:filename]).to eql("logo.png")
    expect(body[:attachments].first[:content].length > 0).to be true
    expect(body[:attachments].first[:content_id]).to_not be_nil
  end

  it "properly handles from display name" do
    message = TestMailerWithDisplayName
      .text_only("test@example.org", "Test!")

    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("Test <test@example.com>")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to be nil
    expect(body[:text]).to eql("text")
    expect(body[:headers]).to be nil
  end

  it "keeps display names in to, cc, bcc and reply_to" do
    message = TestMailer.text_only(['"Doe, John" <john@example.org>', "plain@example.org"], "Test!")
    message.cc = "Jane <jane@example.org>"
    message.bcc = "Audit <audit@example.org>"
    message.reply_to = "Support <support@example.org>"

    body = @mailer.build_resend_params(message)
    expect(body[:to]).to eql(['"Doe, John" <john@example.org>', "plain@example.org"])
    expect(body[:cc]).to eql(["Jane <jane@example.org>"])
    expect(body[:bcc]).to eql(["Audit <audit@example.org>"])
    expect(body[:reply_to]).to eql(["Support <support@example.org>"])
  end

  it "properly creates header through headers method" do
    message = TestMailer.with_headers_method("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql("<p>html</p>")
    expect(body[:text]).to eql("txt")
    expect(body[:headers]["X-Entity-Ref-ID"]).to eql("123")
  end

  it "#build_resend_params properly overwrites #headers" do
    message = TestMailer.with_overwritten_headers("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:from]).to eql("test@example.com")
    expect(body[:tags]).to eql(nil)
    expect(body[:to]).to eql(["test@example.org"])
    expect(body[:html]).to eql("<p>html</p>")
    expect(body[:text]).to eql("txt")
    expect(body[:headers]["X-Entity-Ref-ID"]).to eql("overwritten")
  end

  it "#build_resend_params handles nil values" do
    message = TestMailer.with_nil_header_values("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    expect(body[:headers].keys).to eq(["custom-header2"])
  end

  it "filters content-transfer-encoding from custom headers" do
    expect(Resend::Mailer::IGNORED_HEADERS).to include("content-transfer-encoding")

    message = TestMailer.html_text_msg("test@example.org", "Test!")
    body = @mailer.build_resend_params(message)
    headers = body[:headers] || {}
    expect(headers).not_to have_key("Content-Transfer-Encoding")
  end
end
