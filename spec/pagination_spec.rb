# frozen_string_literal: true

RSpec.describe "Pagination" do
  before do
    Resend.configure do |config|
      config.api_key = "re_123"
    end
  end

  describe "PaginationHelper" do
    describe ".build_paginated_path" do
      it "returns base path when no query params provided" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys")
        expect(path).to eq("api-keys")
      end

      it "returns base path when empty query params provided" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", {})
        expect(path).to eq("api-keys")
      end

      it "builds path with limit parameter" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { limit: 10 })
        expect(path).to eq("api-keys?limit=10")
      end

      it "builds path with after parameter" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { after: "key_123" })
        expect(path).to eq("api-keys?after=key_123")
      end

      it "builds path with before parameter" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { before: "key_456" })
        expect(path).to eq("api-keys?before=key_456")
      end

      it "builds path with multiple parameters" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { limit: 25, after: "key_123" })
        expect(path).to include("limit=25")
        expect(path).to include("after=key_123")
        expect(path).to include("api-keys?")
        expect(path).to include("&")
      end

      it "URL encodes parameter values" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { after: "key with spaces" })
        expect(path).to eq("api-keys?after=key+with+spaces")
      end

      it "filters out nil values" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { limit: 10, after: nil, before: "key_123" })
        expect(path).to include("limit=10")
        expect(path).to include("before=key_123")
        expect(path).not_to include("after")
      end

      it "builds path with any limit value (validation deferred to API)" do
        path = Resend::PaginationHelper.build_paginated_path("api-keys", { limit: 0 })
        expect(path).to eq("api-keys?limit=0")

        path = Resend::PaginationHelper.build_paginated_path("api-keys", { limit: 101 })
        expect(path).to eq("api-keys?limit=101")
      end
    end
  end

  describe "ApiKeys.list with pagination" do
    it "should accept pagination parameters" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "6e3c3d83-05dc-4b51-acfc-fe8972738bd0",
            "name" => "test1",
            "created_at" => "2023-04-21 01:31:02.671414+00"
          }
        ],
        "has_more": true
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("limit=10")
        expect(path).to include("after=key_123")
        request_instance
      end

      params = { limit: 10, after: "key_123" }
      result = Resend::ApiKeys.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be true
      expect(result[:data].length).to eql(1)
    end
  end

  describe "Audiences.list with pagination" do
    it "should accept pagination parameters" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "78261eea-8f8b-4381-83c6-79fa7120f1cf",
            "name" => "Developers"
          }
        ],
        "has_more": false
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("segments")  # Audiences is an alias to Segments
        expect(path).to include("limit=5")
        request_instance
      end

      params = { limit: 5 }
      result = Resend::Audiences.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be false
    end
  end

  describe "Broadcasts.list with pagination" do
    it "should accept pagination parameters" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "b6d24b8e-af0b-4c3c-be0c-359bf9d251d2",
            "name" => "Weekly Newsletter"
          }
        ],
        "has_more": true
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("before=broadcast_456")
        request_instance
      end

      params = { before: "broadcast_456" }
      result = Resend::Broadcasts.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be true
    end
  end

  describe "Contacts.list with pagination" do
    it "should accept pagination parameters (new style)" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "e169aa45-1ecf-4183-9955-b1499d5701d3",
            "email" => "steve.wozniak@gmail.com"
          }
        ],
        "has_more": false
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to eql("audiences/audience_123/contacts?limit=20")
        request_instance
      end

      params = { audience_id: "audience_123", limit: 20 }
      result = Resend::Contacts.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be false
    end

    it "should accept pagination parameters with audience_id" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "e169aa45-1ecf-4183-9955-b1499d5701d3",
            "email" => "steve.wozniak@gmail.com"
          }
        ],
        "has_more": false
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("audiences/audience_123/contacts")
        expect(path).to include("limit=20")
        request_instance
      end

      result = Resend::Contacts.list(audience_id: "audience_123", limit: 20)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be false
    end
  end

  describe "Domains.list with pagination" do
    it "should accept pagination parameters" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "d91cd9bd-1176-453e-8fc1-35364d380206",
            "name" => "example.com"
          }
        ],
        "has_more": true
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("limit=50")
        expect(path).to include("after=domain_789")
        request_instance
      end

      params = { limit: 50, after: "domain_789" }
      result = Resend::Domains.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be true
    end
  end

  describe "Topics.list with pagination" do
    it "accepts pagination parameters" do
      resp = {
        "object": "list",
        "data": [
          {
            "id" => "b6d24b8e-af0b-4c3c-be0c-359bbd97381e",
            "name" => "Weekly Newsletter"
          }
        ],
        "has_more": false
      }

      request_instance = instance_double(Resend::Request)
      allow(request_instance).to receive(:perform).and_return(resp)
      allow(Resend::Request).to receive(:new) do |path, body, verb|
        expect(path).to include("limit=15")
        expect(path).to include("before=topic_456")
        request_instance
      end

      params = { limit: 15, before: "topic_456" }
      result = Resend::Topics.list(params)
      expect(result[:object]).to eql("list")
      expect(result[:has_more]).to be false
    end
  end

  describe "notice for list without limit" do
    let(:list_resp) { { "object": "list", "data": [], "has_more": false } }

    before do
      Resend::PaginationHelper.instance_variable_set(:@warned_missing_limit, nil)
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(list_resp)
    end

    {
      "ApiKeys" => -> { Resend::ApiKeys },
      "Audiences" => -> { Resend::Audiences },
      "Broadcasts" => -> { Resend::Broadcasts },
      "Domains" => -> { Resend::Domains },
      "Segments" => -> { Resend::Segments }
    }.each do |name, resource|
      it "warns once when #{name}.list is called without limit" do
        expect { resource.call.list }.to output(/\[Resend\] From March 9, 2027.*without `limit` returns only the first 100 items.*list_all/).to_stderr
        expect { resource.call.list }.not_to output.to_stderr
      end

      it "does not warn when #{name}.list is called with limit" do
        expect { resource.call.list(limit: 10) }.not_to output.to_stderr
      end
    end

    it "does not warn when limit is passed with a string key" do
      expect { Resend::Domains.list({ "limit" => 10 }) }.not_to output.to_stderr
    end

    it "still sends the request without a limit" do
      allow(Resend::Request).to receive(:new).and_call_original
      expect { Resend::Domains.list }.to output.to_stderr
      expect(Resend::Request).to have_received(:new).with("domains", {}, "get")
    end

    it "warns when listing a segment's contacts without limit" do
      expect { Resend::Contacts.list(segment_id: "seg_1") }.to output(/Resend::Contacts.list_all/).to_stderr
    end

    it "warns when listing an audience's contacts without limit" do
      expect { Resend::Contacts.list(audience_id: "aud_1") }.to output(/Resend::Contacts.list_all/).to_stderr
    end

    it "does not warn when listing a segment's contacts with limit" do
      expect { Resend::Contacts.list(segment_id: "seg_1", limit: 10) }.not_to output.to_stderr
    end

    it "does not warn for unscoped contacts list" do
      expect { Resend::Contacts.list }.not_to output.to_stderr
    end
  end

  describe "list_all auto-pager" do
    def stub_pages(pages)
      paths = []
      allow(Resend::Request).to receive(:new) do |path, _body, _verb|
        paths << path
        instance_double(Resend::Request, perform: pages.fetch(paths.length - 1))
      end
      paths
    end

    it "walks every page passing the last id as after and stops when has_more is false" do
      paths = stub_pages([
        { object: "list", has_more: true, data: [{ "id" => "d1" }, { "id" => "d2" }] },
        { object: "list", has_more: true, data: [{ "id" => "d3" }] },
        { object: "list", has_more: false, data: [{ "id" => "d4" }] }
      ])

      ids = Resend::Domains.list_all.map { |d| d["id"] }

      expect(ids).to eq(%w[d1 d2 d3 d4])
      expect(paths).to eq(["domains?limit=100", "domains?limit=100&after=d2", "domains?limit=100&after=d3"])
    end

    it "uses the caller's limit, keeps filters, and ignores after/before" do
      paths = stub_pages([
        { object: "list", has_more: true, data: [{ "id" => "c1" }] },
        { object: "list", has_more: false, data: [{ "id" => "c2" }] }
      ])

      items = Resend::Contacts.list_all(segment_id: "seg_1", limit: 1, after: "x", before: "y").to_a

      expect(items.length).to eq(2)
      expect(paths).to eq(["segments/seg_1/contacts?limit=1", "segments/seg_1/contacts?limit=1&after=c1"])
    end

    it "stops after a single page when has_more is false" do
      paths = stub_pages([{ object: "list", has_more: false, data: [{ "id" => "k1" }] }])

      expect(Resend::ApiKeys.list_all.to_a.length).to eq(1)
      expect(paths.length).to eq(1)
    end

    it "is lazy and does not request until iterated" do
      paths = stub_pages([{ object: "list", has_more: true, data: [{ "id" => "b1" }] }])

      enum = Resend::Broadcasts.list_all
      expect(paths).to be_empty
      expect(enum.first["id"]).to eq("b1")
      expect(paths.length).to eq(1)
    end

    it "starts from the first page each time the enumerator is iterated" do
      page1 = { object: "list", has_more: true, data: [{ "id" => "d1" }] }
      page2 = { object: "list", has_more: false, data: [{ "id" => "d2" }] }
      paths = stub_pages([page1, page2, page1, page2])

      enum = Resend::Domains.list_all
      expect(enum.count).to eq(2)
      expect(enum.to_a.map { |d| d["id"] }).to eq(%w[d1 d2])
      expect(paths).to eq(["domains?limit=100", "domains?limit=100&after=d1",
                           "domains?limit=100", "domains?limit=100&after=d1"])
    end

    it "accepts string keys and still ignores after/before" do
      paths = stub_pages([{ object: "list", has_more: false, data: [{ "id" => "d1" }] }])

      Resend::Domains.list_all({ "limit" => 10, "after" => "x" }).to_a

      expect(paths).to eq(["domains?limit=10"])
    end

    it "raises API errors from the iteration" do
      allow(Resend::Request).to receive(:new).and_raise(Resend::Error::InvalidRequestError.new("bad", 422))

      expect { Resend::Segments.list_all.to_a }.to raise_error(Resend::Error::InvalidRequestError)
    end
  end
end