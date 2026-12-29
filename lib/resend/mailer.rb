# frozen_string_literal: true

require "resend"

module Resend
  # Mailer class used by railtie
  class Mailer
    attr_accessor :config, :settings

    # These are set as `headers` by the Rails API, but these will be filtered out
    # when constructing the Resend API payload, since they're are sent as post params.
    # https://resend.com/docs/api-reference/emails/send-email
    IGNORED_HEADERS = %w[
      cc bcc
      from reply-to to subject mime-version
      html text
      content-type content-transfer-encoding tags scheduled_at scheduled-at
      headers options
    ].freeze

    SUPPORTED_OPTIONS = %w[idempotency_key].freeze

    def initialize(config)
      @config = config
      raise Resend::Error, "Make sure your API Key is set" unless Resend.api_key

      # avoids NilError exception
      @settings = { return_response: true }
    end

    #
    # Overwritten deliver! method
    #
    # @param Mail mail
    #
    # @return Object resend response
    #
    def deliver!(mail)
      params = build_resend_params(mail)
      options = get_options(mail) if mail[:options].present?
      resp = Resend::Emails.send(params, options: options || {})
      mail.message_id = resp[:id] if resp[:error].nil?
      resp
    end

    #
    # Builds the payload for sending
    #
    # @param Mail mail rails mail object
    #
    # @return Hash hash with all Resend params
    #
    def build_resend_params(mail)
      params = {
        from: get_from(mail),
        to: get_recipients(mail, :to),
        subject: mail.subject
      }
      params.merge!(get_addons(mail))
      params.merge!(get_headers(mail), get_tags(mail), get_scheduled_at(mail))
      params[:attachments] = get_attachments(mail) if mail.attachments.present?
      params.merge!(get_contents(mail))
      params
    end

    #
    # Add custom headers fields.
    #
    # Both ways are supported:
    #
    #   1. Through the `#mail()` method ie:
    #     mail(headers: { "X-Custom-Header" => "value" })
    #
    #   2. Through the Rails `#headers` method ie:
    #     headers["X-Custom-Header"] = "value"
    #
    #
    # setting the header values through the `#mail` method will overwrite values set
    # through the `#headers` method using the same key.
    #
    # @param Mail mail Rails Mail object
    #
    # @return Hash hash with headers param
    #
    def get_headers(mail)
      params = {}

      if mail[:headers].present? || unignored_headers(mail).present?
        params[:headers] = {}
        params[:headers].merge!(headers_values(mail)) if unignored_headers(mail).present?
        params[:headers].merge!(mail_headers_values(mail)) if mail[:headers].present?
      end

      params
    end

    #
    # Adds additional options fields.
    # Currently supports only :idempotency_key
    #
    # @param Mail mail Rails Mail object
    # @return Hash hash with headers param
    #
    def get_options(mail)
      opts = {}
      if mail[:options].present?
        opts.merge!(mail[:options].unparsed_value)
        opts.delete_if { |k, _v| !SUPPORTED_OPTIONS.include?(k.to_s) }
      end
      opts
    end

    # Remove nils from header values
    def cleanup_headers(headers)
      headers.delete_if { |_k, v| v.nil? }
    end

    # Gets the values of the headers that are set through the `#mail` method
    #
    # @param Mail mail Rails Mail object
    # @return Hash hash with mail headers values
    def mail_headers_values(mail)
      params = {}
      mail[:headers].unparsed_value.each do |k, v|
        params[k.to_s] = v
      end
      cleanup_headers(params)
      params
    end

    # Gets the values of the headers that are set through the `#headers` method
    #
    # @param Mail mail Rails Mail object
    # @return Hash hash with headers values
    def headers_values(mail)
      params = {}
      unignored_headers(mail).each do |h|
        params[h.name.to_s] = h.unparsed_value
      end
      cleanup_headers(params)
      params
    end

    #
    # Add tags fields
    #
    # @param Mail mail Rails Mail object
    #
    # @return Hash hash with tags param
    #
    def get_tags(mail)
      params = {}
      params[:tags] = mail[:tags].unparsed_value if mail[:tags].present?
      params
    end

    #
    # Add scheduled_at field
    #
    # @param Mail mail Rails Mail object
    #
    # @return Hash hash with scheduled_at param
    #
    def get_scheduled_at(mail)
      params = {}
      params[:scheduled_at] = mail[:scheduled_at].unparsed_value if mail[:scheduled_at]&.unparsed_value.present?
      params
    end

    #
    # Add cc, bcc, reply_to fields
    #
    # @param Mail mail Rails Mail Object
    #
    # @return Hash hash containing cc/bcc/reply_to attrs
    #
    def get_addons(mail)
      params = {}
      params[:cc] = get_recipients(mail, :cc) if mail.cc.present?
      params[:bcc] = get_recipients(mail, :bcc) if mail.bcc.present?
      params[:reply_to] = get_recipients(mail, :reply_to) if mail.reply_to.present?
      params
    end

    #
    # Gets the body of the email
    #
    # @param Mail mail Rails Mail Object
    #
    # @return Hash hash containing html/text or both attrs
    #
    def get_contents(mail)
      params = {}
      case mail.mime_type
      when "text/plain"
        params[:text] = mail.body.decoded
      when "text/html"
        params[:html] = mail.body.decoded
      when "multipart/alternative", "multipart/mixed", "multipart/related"
        params[:text] = mail.text_part.decoded if mail.text_part
        params[:html] = mail.html_part.decoded if mail.html_part
      end
      params
    end

    #
    # Properly gets the `from` attr
    #
    # @param Mail input object
    #
    # @return String `from` string
    #
    def get_from(input)
      return input.from.first if input[:from].nil?

      from = input[:from].formatted
      return from.first if from.is_a? Array

      from.to_s
    end

    #
    # Gets a recipient attr (to, cc, bcc, reply_to) keeping display names
    #
    # @param Mail mail Rails Mail object
    # @param Symbol name of the attr
    #
    # @return Array formatted addresses, or the raw value if it could not be parsed
    #
    def get_recipients(mail, name)
      field = mail[name]
      return field.formatted if field.respond_to?(:formatted)

      mail.public_send(name)
    end

    #
    # Handle attachments when present
    #
    # @return Array attachments array
    #
    def get_attachments(mail)
      attachments = []
      mail.attachments.each do |part|
        attachment = {
          filename: part.filename,
          content: part.body.decoded.bytes
        }

        # Rails uses the auto generated cid for inline attachments
        attachment[:content_id] = part.cid if part.inline?
        attachments.append(attachment)
      end
      attachments
    end

    #
    # Get all headers that are not ignored
    #
    # @param Mail mail
    #
    # @return Array headers
    #
    def unignored_headers(mail)
      @unignored_headers ||= mail.header_fields.reject { |h| IGNORED_HEADERS.include?(h.name.downcase) }
    end
  end
end
