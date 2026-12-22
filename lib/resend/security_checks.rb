# frozen_string_literal: true

module Resend
  # security checks api wrapper
  module SecurityChecks
    class << self
      # https://resend.com/docs/api-reference/security-checks/list-security-checks
      def list
        Resend::Request.new("security-checks", {}, "get").perform
      end

      # https://resend.com/docs/api-reference/security-checks/retrieve-security-check
      def get(security_check_id)
        if security_check_id.nil? || security_check_id.empty?
          raise ArgumentError, "Missing required `security_check_id` field"
        end

        Resend::Request.new("security-checks/#{ERB::Util.url_encode(security_check_id)}", {}, "get").perform
      end

      # Retrieve the API keys, apps, or client versions that a security check flags.
      # Up to 250 findings. `finding_count` on the check is the full number.
      #
      # https://resend.com/docs/api-reference/security-checks/list-security-check-findings
      def list_findings(security_check_id)
        if security_check_id.nil? || security_check_id.empty?
          raise ArgumentError, "Missing required `security_check_id` field"
        end

        path = "security-checks/#{ERB::Util.url_encode(security_check_id)}/findings"
        Resend::Request.new(path, {}, "get").perform
      end

      # https://resend.com/docs/api-reference/security-checks/run-security-checks
      def recheck
        Resend::Request.new("security-checks/recheck", {}, "post").perform
      end
    end
  end
end
