# frozen_string_literal: true

module Resend
  # Helper class for building paginated query strings
  class PaginationHelper
    class << self
      # Builds a paginated path with query parameters
      #
      # @param base_path [String] the base API path
      # @param query_params [Hash] optional pagination parameters
      # @option query_params [Integer] :limit Number of items to retrieve (max 100)
      # @option query_params [String] :after ID after which to retrieve more items
      # @option query_params [String] :before ID before which to retrieve more items
      # @return [String] the path with query parameters
      def build_paginated_path(base_path, query_params = nil)
        return base_path if query_params.nil? || query_params.empty?

        # Filter out nil values and convert to string keys
        filtered_params = query_params.compact.transform_keys(&:to_s)

        # Build query string
        query_string = filtered_params.map { |k, v| "#{k}=#{CGI.escape(v.to_s)}" }.join("&")

        return base_path if query_string.empty?

        "#{base_path}?#{query_string}"
      end

      # Warns (once per process per method) when a list call is made without `limit`.
      # The request itself is unchanged.
      #
      # @param method_name [String] the list method being called, e.g. "Resend::Domains.list"
      # @param params [Hash] the params passed to the list call
      def warn_missing_limit(method_name, params)
        return unless params.nil? || params.transform_keys(&:to_sym)[:limit].nil?

        @warned_missing_limit ||= {}
        return if @warned_missing_limit[method_name]

        @warned_missing_limit[method_name] = true
        warn "[Resend] From March 9, 2027, calling #{method_name} without `limit` returns only the first " \
             "100 items (check `has_more`) instead of every item. " \
             "Pass `limit` and page with `after`. " \
             "See https://resend.com/docs/api-reference/pagination"
      end
    end
  end
end
