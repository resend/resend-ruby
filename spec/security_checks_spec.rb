# frozen_string_literal: true

RSpec.describe "Security Checks" do
  before do
    Resend.configure do |config|
      config.api_key = "re_123"
    end
  end

  describe "list" do
    it "should list security checks" do
      resp = {
        "object": "list",
        "has_more": false,
        "data": [
          {
            "object" => "security_check",
            "id" => "sdks.up_to_date",
            "severity" => "medium",
            "status" => "failed",
            "finding_count" => 1,
            "findings" => [
              {
                "object" => "sdk_version",
                "id" => "resend-node@3.2.0",
                "name" => "resend-node 3.2.0",
                "latest_version" => nil,
                "api_key_names" => nil,
                "caller_count" => nil
              }
            ]
          }
        ]
      }
      expect(Resend::Request).to receive(:new).with("security-checks", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(resp)
      checks = Resend::SecurityChecks.list
      expect(checks[:data].first["id"]).to eql("sdks.up_to_date")
      expect(checks[:data].first["findings"].first["latest_version"]).to be_nil
    end
  end

  describe "get" do
    it "should get a security check" do
      resp = {
        "object": "security_check",
        "id": "api_keys.recently_used",
        "status": "passed",
        "findings": []
      }
      expect(Resend::Request).to receive(:new)
        .with("security-checks/api_keys.recently_used", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return(resp)
      check = Resend::SecurityChecks.get("api_keys.recently_used")
      expect(check[:id]).to eql("api_keys.recently_used")
    end

    it "should escape the id" do
      expect(Resend::Request).to receive(:new).with("security-checks/a%2Fb%3Fc", {}, "get").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return({})
      Resend::SecurityChecks.get("a/b?c")
    end

    it "should raise when the id is empty" do
      expect { Resend::SecurityChecks.get("") }.to raise_error(ArgumentError)
    end
  end

  describe "recheck" do
    it "should post to the recheck endpoint" do
      expect(Resend::Request).to receive(:new).with("security-checks/recheck", {}, "post").and_call_original
      allow_any_instance_of(Resend::Request).to receive(:perform).and_return({ "object": "security_check_recheck" })
      resp = Resend::SecurityChecks.recheck
      expect(resp[:object]).to eql("security_check_recheck")
    end
  end
end
