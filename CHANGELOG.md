# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **Auto-pagination** - New `list_all(params = {})` on `Resend::ApiKeys`, `Resend::Broadcasts`, `Resend::Domains`, `Resend::Segments` (and its `Resend::Audiences` alias) and `Resend::Contacts`. It returns a lazy `Enumerator` over every item, requesting pages with `limit` (the caller's, or 100 by default) and `after` set to the last item's id until `has_more` is false. Accepts the same filters as `list` (`after`/`before` are ignored). API errors are raised from the iteration.
- **Notice for `list` without `limit`** - From March 9, 2027, calling `list` without `limit` on `Resend::ApiKeys`, `Resend::Broadcasts`, `Resend::Domains`, `Resend::Segments`/`Resend::Audiences`, and `Resend::Contacts` with `segment_id`/`audience_id` returns only the first 100 items plus `has_more`, instead of every item, matching the other list endpoints. These calls now print a one-time `[Resend]` notice per method to stderr. Pass `limit` and page with `after`, or use `list_all`. Requests are unchanged.

## [1.7.0] - 2026-07-31

### Added

- **Suppressions** - New `Resend::Suppressions` module to add (`add`), list (`list`), retrieve (`get`), and remove (`remove`) suppressed email addresses. `get` and `remove` accept either a suppression ID or the suppressed email address. `list` supports `origin` filtering (`bounce`, `complaint`, `manual`) plus the standard `limit`/`after`/`before` pagination params. New `Resend::Suppressions::Batch` module handles up to 100 addresses at a time via `add` and `remove`. ([#208](https://github.com/resend/resend-ruby/pull/208))

### Changed

- ⚠️ **404 responses now raise `Resend::Error::NotFoundError`** instead of `Resend::Error::InvalidRequestError`, matching the documented intent of the (previously unreachable) `NotFoundError` class. Code rescuing `Resend::Error` or `Resend::Error::ServerError` is unaffected; code rescuing `InvalidRequestError` specifically to catch 404s should rescue `NotFoundError` instead. ([#210](https://github.com/resend/resend-ruby/pull/210))

## [1.6.0] - 2026-07-09

### Added

- **OAuth grants** - New `Resend::OAuthGrants` module to list (`GET /oauth/grants`) and revoke (`DELETE /oauth/grants/:id`) OAuth grants. `list` supports the standard `limit`/`after`/`before` pagination params. ([#197](https://github.com/resend/resend-ruby/pull/197))
- **Domain claims** - New `Resend::Domains::Claims` module to claim a domain verified by another account (`create`), retrieve the latest claim (`get`), and trigger verification/ownership transfer (`verify`). ([#194](https://github.com/resend/resend-ruby/pull/194))

## [1.0.0] - 2025-10-31

### Overview

This major release introduces breaking changes to the Contacts API and deprecates the Audiences API in favor of Segments. **If you only use the SDK for sending emails or the Audiences API, you can upgrade to v1.0.0 without any code changes.** The breaking changes are limited to the Contacts API only.

### ⚠️ BREAKING CHANGES

#### Contacts API Changes

- ⚠️ **Change `Contacts.create` to accept hash parameter with optional `audience_id`** - Previously required `audience_id` in params, now it's optional. Supports global contacts.
- ⚠️ **Change `Contacts.get` from `get(audience_id, id)` to `get(params)`** - Now accepts a hash with optional `audience_id` and required `id` or `email`. Raises `ArgumentError: "Missing \`id\` or \`email\` field"` when neither is provided.
- ⚠️ **Change `Contacts.list` from `list(audience_id, params = {})` to `list(params = {})`** - Now accepts a hash with optional `audience_id` and pagination params
- ⚠️ **Change `Contacts.remove` from `remove(audience_id, contact_id)` to `remove(params)`** - Now accepts a hash with optional `audience_id` and required `id` or `email`. Raises `ArgumentError: "Missing \`id\` or \`email\` field"` when neither is provided.
- ⚠️ **Change `Contacts.update` error message** - Error changed from `"id or email is required"` to `"Missing \`id\` or \`email\` field"` to match Node.js SDK format
- ⚠️ **Change `Contacts.update` to accept optional `audience_id`** - Previously required `audience_id` in params, now it's optional

**Before (v0.x):**

```ruby
# Methods used positional arguments and required audience_id
Resend::Contacts.create(audience_id: "aud_123", email: "user@example.com", first_name: "John")
contact = Resend::Contacts.get("aud_123", "contact_123")
contacts = Resend::Contacts.list("aud_123")
contacts = Resend::Contacts.list("aud_123", limit: 10)
Resend::Contacts.update(audience_id: "aud_123", id: "contact_123", first_name: "Jane")
Resend::Contacts.remove("aud_123", "contact_123")
```

**After (v1.0.0):**

```ruby
# Methods use hash parameters and support optional audience_id
# Global contacts (no audience_id)
Resend::Contacts.create(email: "user@example.com", first_name: "John")
contact = Resend::Contacts.get(id: "contact_123")
contact = Resend::Contacts.get(email: "user@example.com")
contacts = Resend::Contacts.list
contacts = Resend::Contacts.list(limit: 10)
Resend::Contacts.update(id: "contact_123", first_name: "Jane")
Resend::Contacts.remove(id: "contact_123")

# Audience-scoped contacts (with audience_id)
Resend::Contacts.create(audience_id: "aud_123", email: "user@example.com", first_name: "John")
contact = Resend::Contacts.get(audience_id: "aud_123", id: "contact_123")
contacts = Resend::Contacts.list(audience_id: "aud_123", limit: 10)
Resend::Contacts.update(audience_id: "aud_123", id: "contact_123", first_name: "Jane")
Resend::Contacts.remove(audience_id: "aud_123", id: "contact_123")
```

#### Audiences API Deprecated

- ⚠️ **Deprecate `Resend::Audiences` in favor of `Resend::Segments`** - The Audiences module has been replaced with Segments. A backward-compatible alias `Audiences = Segments` has been added, so existing code will continue to work.

**Migration (Recommended):**

Update your code to use `Segments` instead of `Audiences`:

```ruby
# Before (still works but deprecated)
Resend::Audiences.create(name: "My Audience")
Resend::Audiences.get("audience_123")
Resend::Audiences.list
Resend::Audiences.remove("audience_123")

# After (recommended)
Resend::Segments.create(name: "My Segment")
Resend::Segments.get("segment_123")
Resend::Segments.list
Resend::Segments.remove("segment_123")
```

**Note:** The `Audiences` alias is deprecated and may be removed in a future major version. Please migrate to `Segments`.

### Added

#### New API Modules

- Add `Resend::Templates` API for managing email templates
  - `Templates.create` - Create a new template
  - `Templates.get` - Retrieve a template by ID
  - `Templates.update` - Update an existing template
  - `Templates.publish` - Publish a template
  - `Templates.duplicate` - Duplicate an existing template
  - `Templates.list` - List all templates with pagination
  - `Templates.remove` - Delete a template
- Add `Resend::Topics` API for managing topics
  - `Topics.create` - Create a new topic
  - `Topics.get` - Retrieve a topic by ID
  - `Topics.update` - Update a topic
  - `Topics.list` - List all topics with pagination
  - `Topics.remove` - Delete a topic
- Add `Resend::Segments` API for managing segments (replacement for Audiences)
  - `Segments.create` - Create a new segment
  - `Segments.get` - Retrieve a segment by ID
  - `Segments.list` - List all segments
  - `Segments.remove` - Delete a segment
- Add `Resend::ContactProperties` API for managing custom contact properties
  - `ContactProperties.update` - Update contact properties (validates and raises `ArgumentError: "Missing \`id\` field"` when id is not provided)
  - `ContactProperties.get` - Retrieve contact properties by ID
- Add `Resend::Contacts::Segments` API for managing contact-segment relationships
  - `Contacts::Segments.list` - List all segments for a contact
  - `Contacts::Segments.add` - Add a contact to a segment
  - `Contacts::Segments.remove` - Remove a contact from a segment
- Add `Resend::Contacts::Topics` API for managing contact topic subscriptions
  - `Contacts::Topics.list` - List topic subscriptions for a contact
  - `Contacts::Topics.update` - Update topic subscriptions (opt-in/opt-out) for a contact

#### Contacts API Enhancements

- Add support for `email` parameter in `Contacts.get` and `Contacts.remove` methods (can now use email instead of ID)
- Add `audience_id` support in Contacts API methods for scoped operations
- Add support for global contacts (contacts not scoped to a specific audience/segment)
- Add validation error messages matching Node.js SDK format with backticks around field names

#### Broadcasts API Updates

- Add deprecation warnings for `audience_id` in `Broadcasts.create` and `Broadcasts.update` (use `segment_id` instead)

### Removed

- Remove deprecated `send_email` method from `Resend::Emails` module (use `Resend::Emails.send` instead)

[Unreleased]: https://github.com/resend/resend-ruby/compare/v1.23.0...HEAD
[1.7.0]: https://github.com/resend/resend-ruby/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/resend/resend-ruby/compare/v1.5.0...v1.6.0
[1.0.0]: https://github.com/resend/resend-ruby/compare/v0.26.0...v1.0.0
