# frozen_string_literal: true

require_relative "../lib/resend"

raise if ENV["RESEND_API_KEY"].nil?

Resend.api_key = ENV["RESEND_API_KEY"]

def create
  params = {
    name: "example@example.com",
    region: "us-east-1",
    custom_return_path: "outbound",
  }
  domain = Resend::Domains.create(params)
  puts domain

  Resend::Domains.remove domain[:id]
  puts "deleted #{domain[:id]}"
end

def create_with_tracking
  params = {
    name: "example@example.com",
    region: "us-east-1",
    tracking_subdomain: "links",
  }
  domain = Resend::Domains.create(params)
  puts "open_tracking: #{domain[:open_tracking]}"
  puts "click_tracking: #{domain[:click_tracking]}"
  puts "tracking_subdomain: #{domain[:tracking_subdomain]}"
  puts domain

  Resend::Domains.remove domain[:id]
  puts "deleted #{domain[:id]}"
end

def get
  domain = Resend::Domains.create({name: "test"})
  puts "created domain id: #{domain[:id]}"

  retrieved = Resend::Domains.get domain[:id]
  puts "retrieved domain: #{retrieved[:id]}"
  puts retrieved

  Resend::Domains.remove retrieved[:id]
  puts "deleted #{retrieved[:id]}"
end

def update
  domain = Resend::Domains.create({name: "test"})
  puts "created domain id: #{domain[:id]}"

  params = {
    id: domain[:id],
    open_tracking: false,
    click_tracking: false,
    tls: "enforced",
    tracking_subdomain: "links",
  }
  updated = Resend::Domains.update(params)
  puts "updated domain: #{updated[:id]}"
  puts updated
end

def list
  domains = Resend::Domains.list({ limit: 10 })
  puts domains

  # Example with pagination
  paginated_domains = Resend::Domains.list({ limit: 20, before: "domain_id_here" })
  puts "Paginated domains (limit 20, before domain_id_here):"
  puts paginated_domains
end

def remove
  domain = Resend::Domains.create({name: "test"})
  puts "created domain id: #{domain[:id]}"
  Resend::Domains.remove domain[:id]
  puts "deleted #{domain[:id]}"
end

def verify
  domain = Resend::Domains.create({name: "test2"})
  puts "created domain id: #{domain[:id]}"

  Resend::Domains.verify domain[:id]
  puts "verified #{domain[:id]}"

  Resend::Domains.remove domain[:id]
  puts "deleted #{domain[:id]}"
end

create
create_with_tracking
get
update
list
remove
verify
