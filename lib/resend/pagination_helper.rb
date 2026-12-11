# frozen_string_literal: true

module Resend
  # Helper class for building paginated query strings
  class PaginationHelper
    # Page size used by auto-pagers when the caller does not pass `limit`
    DEFAULT_AUTO_PAGE_LIMIT = 100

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
      # @param auto_pager [String] the auto-pager to suggest, e.g. "Resend::Domains.list_all"
      # @param params [Hash] the params passed to the list call
      def warn_missing_limit(method_name, auto_pager, params)
        return unless params.nil? || params.transform_keys(&:to_sym)[:limit].nil?

        @warned_missing_limit ||= {}
        return if @warned_missing_limit[method_name]

        @warned_missing_limit[method_name] = true
        warn "[Resend] From March 9, 2027, calling #{method_name} without `limit` returns only the first " \
             "100 items (check `has_more`) instead of every item. " \
             "Pass `limit` and page with `after`, or use #{auto_pager} to fetch every item. " \
             "See https://resend.com/docs/api-reference/pagination"
      end

      # Lazily iterates every item of a cursor-paginated list endpoint.
      #
      # Requests pages with `limit` (the caller's, or 100 by default), then
      # `after` = id of the last item of the previous page, until `has_more` is false.
      # API errors are raised from the iteration, as with any other call.
      #
      # @param params [Hash] list params; `after`/`before` are ignored
      # @yieldparam page_params [Hash] params for the next page request
      # @yieldreturn [Resend::Response, Hash] the page response
      # @return [Enumerator] an enumerator over every item
      def auto_paginate(params = {}, &fetch_page)
        first_query = first_page_query(params)

        Enumerator.new do |yielder|
          query = first_query
          loop do
            page = fetch_page.call(query)
            data = page[:data] || []
            data.each { |item| yielder << item }
            break unless page[:has_more] && !data.empty?

            query = query.merge(after: item_id(data.last))
          end
        end
      end

      private

      # Symbolizes keys, drops cursors, and applies the default page size.
      def first_page_query(params)
        params = (params || {}).transform_keys(&:to_sym)
        { limit: DEFAULT_AUTO_PAGE_LIMIT }.merge(params.except(:after, :before).compact)
      end

      # List items have string keys when parsed from JSON; accept symbol keys too.
      def item_id(item)
        item[:id] || item["id"]
      end
    end
  end
end
