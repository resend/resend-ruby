# frozen_string_literal: true

module Resend
  # domains api wrapper
  module Domains
    class << self
      # https://resend.com/docs/api-reference/domains/create-domain
      def create(params)
        path = "domains"
        Resend::Request.new(path, params, "post").perform
      end

      # https://resend.com/docs/api-reference/domains/update-domain
      def update(params)
        path = "domains/#{params[:id]}"
        Resend::Request.new(path, params, "patch").perform
      end

      # https://resend.com/docs/api-reference/domains/get-domain
      def get(domain_id = "")
        path = "domains/#{domain_id}"
        Resend::Request.new(path, {}, "get").perform
      end

      # https://resend.com/docs/api-reference/domains/list-domains
      # @note Calling without `limit` is deprecated: from March 9, 2027 the API requires it.
      #   Use {list_all} to iterate every domain.
      def list(params = {})
        Resend::PaginationHelper.warn_missing_limit("Resend::Domains.list", "Resend::Domains.list_all", params)
        path = Resend::PaginationHelper.build_paginated_path("domains", params)
        Resend::Request.new(path, {}, "get").perform
      end

      # Iterates every domain, fetching pages of `limit` (default 100) as needed.
      # @return [Enumerator]
      def list_all(params = {})
        Resend::PaginationHelper.auto_paginate(params) { |page_params| list(page_params) }
      end

      # https://resend.com/docs/api-reference/domains/delete-domain
      def remove(domain_id = "")
        path = "domains/#{domain_id}"
        Resend::Request.new(path, {}, "delete").perform
      end

      # Triggers domain verification. Pass `scope: ["forge"]` to re-check only
      # the Forge record; without a scope the whole domain is verified.
      #
      # https://resend.com/docs/api-reference/domains/verify-domain
      def verify(domain_id = "", params = {})
        path = "domains/#{domain_id}/verify"
        Resend::Request.new(path, params.slice(:scope), "post").perform
      end
    end
  end
end
