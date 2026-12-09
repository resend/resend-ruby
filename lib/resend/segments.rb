# frozen_string_literal: true

module Resend
  # Segments api wrapper
  module Segments
    class << self
      # https://resend.com/docs/api-reference/segments/create-segment
      def create(params)
        path = "segments"
        Resend::Request.new(path, params, "post").perform
      end

      # https://resend.com/docs/api-reference/segments/get-segment
      def get(segment_id = "")
        path = "segments/#{segment_id}"
        Resend::Request.new(path, {}, "get").perform
      end

      # https://resend.com/docs/api-reference/segments/update-segment
      def update(params = {})
        path = "segments/#{params[:segment_id]}"
        Resend::Request.new(path, { name: params[:name] }, "patch").perform
      end

      # https://resend.com/docs/api-reference/segments/list-segments
      # @note Calling without `limit` is deprecated: from March 9, 2027 the API requires it.
      #   Use {list_all} to iterate every segment.
      def list(params = {})
        Resend::PaginationHelper.warn_missing_limit("Resend::Segments.list", "Resend::Segments.list_all", params)
        path = Resend::PaginationHelper.build_paginated_path("segments", params)
        Resend::Request.new(path, {}, "get").perform
      end

      # Iterates every segment, fetching pages of `limit` (default 100) as needed.
      # @return [Enumerator]
      def list_all(params = {})
        Resend::PaginationHelper.auto_paginate(params) { |page_params| list(page_params) }
      end

      # https://resend.com/docs/api-reference/segments/delete-segment
      def remove(segment_id = "")
        path = "segments/#{segment_id}"
        Resend::Request.new(path, {}, "delete").perform
      end
    end
  end
end
