# frozen_string_literal: true

module Resend
  # api keys api wrapper
  module ApiKeys
    class << self
      # https://resend.com/docs/api-reference/api-keys/create-api-key
      def create(params)
        path = "api-keys"
        Resend::Request.new(path, params, "post").perform
      end

      # https://resend.com/docs/api-reference/api-keys/list-api-keys
      # @note Calling without `limit` is deprecated: from March 9, 2027 the API requires it.
      #   Use {list_all} to iterate every API key.
      def list(params = {})
        Resend::PaginationHelper.warn_missing_limit("Resend::ApiKeys.list", "Resend::ApiKeys.list_all", params)
        path = Resend::PaginationHelper.build_paginated_path("api-keys", params)
        Resend::Request.new(path, {}, "get").perform
      end

      # Iterates every API key, fetching pages of `limit` (default 100) as needed.
      # @return [Enumerator]
      def list_all(params = {})
        Resend::PaginationHelper.auto_paginate(params) { |page_params| list(page_params) }
      end

      # https://resend.com/docs/api-reference/api-keys/delete-api-key
      def remove(api_key_id = "")
        path = "api-keys/#{api_key_id}"
        Resend::Request.new(path, {}, "delete").perform
      end

      # https://resend.com/docs/api-reference/api-keys/update-api-key
      def update(params)
        path = "api-keys/#{params[:id]}"
        Resend::Request.new(path, { name: params[:name] }, "patch").perform
      end
    end
  end
end
