# frozen_string_literal: true

RSpec.describe "Security Checks" do
  before do
    Resend.configure do |config|
      config.api_key = "re_123"
    end
  end

  describe "list" do
    it "lists security checks" do
      resp = {
        "object": "list",
        "has_more": false,
        "data": [
          {
            "object" => "security_check",
            "id" => "sdks.up_to_date",
            "severity" => "medium",
            "status" => "failed",
            "name" => "Resend client versions",
            "updated_at" => nil,
            "finding_count" => 1
          }
        ]
      }
      expect(Resend::Request).to receive(:new).with("security-checks", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(resp)
      checks = Resend::SecurityChecks.list
      expect(checks[:data].first["id"]).to eql("sdks.up_to_date")
      expect(checks[:data].first["name"]).to eql("Resend client versions")
      expect(checks[:data].first["updated_at"]).to be_nil
      expect(checks[:data].first["finding_count"]).to eql(1)
    end
  end

  describe "get" do
    it "gets a security check" do
      resp = {
        "object": "security_check",
        "id": "api_keys.recently_used",
        "status": "passed",
        "name": "API key usage",
        "updated_at": "2026-12-10 03:00:00+00",
        "finding_count": 0
      }
      expect(Resend::Request).to receive(:new)
        .with("security-checks/api_keys.recently_used", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(resp)
      check = Resend::SecurityChecks.get("api_keys.recently_used")
      expect(check[:id]).to eql("api_keys.recently_used")
    end

    it "escapes the id" do
      expect(Resend::Request).to receive(:new).with("security-checks/a%2Fb%3Fc", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return({})
      Resend::SecurityChecks.get("a/b?c")
    end

    it "raises when the id is empty" do
      expect { Resend::SecurityChecks.get("") }.to raise_error(ArgumentError)
    end
  end

  describe "list_findings" do
    it "lists the findings of a security check" do
      resp = {
        "object": "list",
        "has_more": false,
        "data": [
          { "object" => "api_key", "id" => "4f1c2b9e-0ce1-4ea6-ab68-afcd6dc2e794", "name" => "ci-deploy" }
        ]
      }
      expect(Resend::Request).to receive(:new)
        .with("security-checks/api_keys.recently_used/findings", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(resp)
      findings = Resend::SecurityChecks.list_findings("api_keys.recently_used")
      expect(findings[:object]).to eql("list")
      expect(findings[:has_more]).to be(false)
      expect(findings[:data].first).to eql(
        { "object" => "api_key", "id" => "4f1c2b9e-0ce1-4ea6-ab68-afcd6dc2e794", "name" => "ci-deploy" }
      )
    end

    it "returns the extra fields of sdk_version findings, which can be null" do
      resp = {
        "object" => "list",
        "has_more" => false,
        "data" => [
          {
            "object" => "sdk_version",
            "id" => "resend-node@5.1.0",
            "name" => "Node.js SDK 5.1.0",
            "latest_version" => "6.48.0",
            "api_key_names" => ["billing-worker"],
            "caller_count" => 1
          },
          {
            "object" => "sdk_version",
            "id" => "resend-node@3.2.0",
            "name" => "Node.js SDK 3.2.0",
            "latest_version" => nil,
            "api_key_names" => nil,
            "caller_count" => nil
          }
        ]
      }
      allow(resp).to receive(:body).and_return(resp)
      allow(HTTParty).to receive(:send).and_return(resp)
      with_values, with_nulls = Resend::SecurityChecks.list_findings("sdks.up_to_date")[:data]
      expect(with_values["latest_version"]).to eql("6.48.0")
      expect(with_values["api_key_names"]).to eql(["billing-worker"])
      expect(with_values["caller_count"]).to eql(1)
      expect(with_nulls).to include("latest_version" => nil, "api_key_names" => nil, "caller_count" => nil)
    end

    it "raises when the check flags members" do
      resp = {
        "statusCode" => 403,
        "name" => "validation_error",
        "message" => "Member findings aren't available through the API. " \
                     "View them in the dashboard, at the check's dashboard_url."
      }
      allow(resp).to receive(:body).and_return(resp)
      allow(HTTParty).to receive(:send).and_return(resp)
      expect { Resend::SecurityChecks.list_findings("members.mfa_enabled") }
        .to raise_error(Resend::Error::ClientError, /Member findings aren't available through the API/)
    end

    it "escapes the id" do
      expect(Resend::Request).to receive(:new).with("security-checks/a%2Fb%3Fc/findings", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return({})
      Resend::SecurityChecks.list_findings("a/b?c")
    end

    it "raises when the id is empty" do
      expect { Resend::SecurityChecks.list_findings("") }.to raise_error(ArgumentError)
    end
  end

  describe "recheck" do
    it "posts to the recheck endpoint" do
      expect(Resend::Request).to receive(:new).with("security-checks/recheck", {}, "post").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return({ "object": "security_check_recheck" })
      resp = Resend::SecurityChecks.recheck
      expect(resp[:object]).to eql("security_check_recheck")
    end
  end
end
