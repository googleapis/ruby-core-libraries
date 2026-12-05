# frozen_string_literal: true

# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require "test_helper"
require "uri"
require "gapic/rest/uri_validation"

class UriValidationTest < Minitest::Test
  UriValidation = Gapic::Rest::UriValidation

  VALID_HTTPS_URLS = [
    "https://other.host/upload?id=1",
    "HTTPS://other.host/upload?Id=AbC",
    "HtTpS://other.host/upload",
    "https://other.host",
    "https://other.host?id=1",
    "https://other.host#frag",
    "https://other.host/café",
    "https://other.host/caf\xC3\xA9".b,
    "https://[::1]:8443/u",
    "https://user:pass@other.host:8443/u",
    URI("https://other.host/upload?id=1")
  ].freeze

  INVALID_HTTPS_URLS = [
    nil,
    "",
    "   ",
    "https:/evil.example/s",
    "https:opaque",
    "https://",
    "https:///path",
    "https://[invalid",
    "https://@/",
    "https://:443/",
    "https://other.host:abc/u",
    "https://user@/u",
    "https://a@b@c/u",
    "https:\\\\evil.com",
    "http:\\\\evil.com",
    "https:/\\evil.com",
    "https://evil.com\\@good.com",
    "https://good.example/s, http://evil.example/s",
    "https://good.example/s\r\nX-Injected: 1",
    "https://good.example/s\nhttp://evil.example/s",
    "https://good.example/s\x00foo",
    "https://good.example/foo bar",
    "https://other.host/\xFF".b.force_encoding(Encoding::UTF_8),
    "https://other.host/u".encode(Encoding::UTF_16LE),
    "http://127.0.0.1:8080/s",
    "HTTP://127.0.0.1:8080/s",
    "http:/evil.example/s",
    "http:opaque",
    "http://[invalid",
    "ftp://example.com/a",
    "ftp:evil",
    "file:///etc/passwd",
    "file:etc/passwd",
    "javascript:alert(1)",
    "data:text/plain;base64,SGVsbG8=",
    "ws://example.com/s",
    "wss://example.com/s",
    "//other.host/upload",
    "/v1/files",
    "v1/files",
    "files:upload",
    "files:café",
    " https://other.host/u",
    "https://other.host/u ",
    "\nhttps://other.host/u",
    "https://other.host/u\n",
    " http://other.host/u",
    URI("http://127.0.0.1:8080/s"),
    URI("ftp://example.com/a")
  ].freeze

  ALLOWED_RELATIVE_REQUEST_URIS = [
    nil,
    "",
    "   ",
    "/v1/files",
    "/v1/files:upload",
    "./v1/files",
    "../v1/files",
    "v1/files",
    "v1/files:upload",
    "files:upload",
    "files:café"
  ].freeze

  REJECTED_REQUEST_URIS = [
    "https:/evil.example/s",
    "https:opaque",
    "https://",
    "https:///path",
    "https://[invalid",
    "https://@/",
    "https://:443/",
    "https://user@/u",
    "https://a@b@c/u",
    "https:\\\\evil.com",
    "http:\\\\evil.com",
    "https:/\\evil.com",
    "https://evil.com\\@good.com",
    "https://good.example/s, http://evil.example/s",
    "https://good.example/s\r\nX-Injected: 1",
    "https://good.example/s\nhttp://evil.example/s",
    "https://good.example/s\x00foo",
    "https://good.example/foo bar",
    "https://other.host/\xFF".b.force_encoding(Encoding::UTF_8),
    "https://other.host/u".encode(Encoding::UTF_16LE),
    "https://other.host/u ",
    "https://other.host/u\n",
    "http://127.0.0.1:8080/s",
    "HTTP://127.0.0.1:8080/s",
    "http:/evil.example/s",
    "http:opaque",
    "http://[invalid",
    "ftp://example.com/a",
    "ftp:evil",
    "file:///etc/passwd",
    "file:etc/passwd",
    "javascript:alert(1)",
    "data:text/plain;base64,SGVsbG8=",
    "ws://example.com/s",
    "wss://example.com/s",
    "custom://example.com/s",
    "//other.host/upload",
    " //other.host/upload",
    " https://other.host/u",
    " http://other.host/u",
    "\thttp://other.host/u",
    URI("http://127.0.0.1:8080/s"),
    URI("ftp://example.com/a")
  ].freeze

  def test_valid_https_url_accepts_valid_inputs
    VALID_HTTPS_URLS.each do |url|
      assert UriValidation.valid_https_url?(url), "Expected valid_https_url? to accept #{url.inspect}"
    end
  end

  def test_valid_https_url_rejects_invalid_inputs
    INVALID_HTTPS_URLS.each do |url|
      refute UriValidation.valid_https_url?(url), "Expected valid_https_url? to reject #{url.inspect}"
    end
  end

  def test_normalize_https_scheme_lowercases_scheme_and_preserves_query_case
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.normalize_https_scheme("HTTPS://other.host/upload?Id=AbC")
    assert_equal "https://OTHER.HOST/Path?Key=Val",
                 UriValidation.normalize_https_scheme("HtTpS://OTHER.HOST/Path?Key=Val")
    assert_equal "https://other.host/u",
                 UriValidation.normalize_https_scheme("https://other.host/u")
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.normalize_https_scheme(URI("HTTPS://other.host/upload?Id=AbC"))
  end

  def test_validate_https_url_bang_normalizes_valid_urls
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.validate_https_url!("HTTPS://other.host/upload?Id=AbC")
    assert_equal "https://other.host/café",
                 UriValidation.validate_https_url!("https://other.host/café")
    assert_equal "https://[::1]:8443/u",
                 UriValidation.validate_https_url!("https://[::1]:8443/u")
    assert_equal "https://other.host/upload?id=1",
                 UriValidation.validate_https_url!(URI("https://other.host/upload?id=1"))
  end

  def test_validate_https_url_bang_rejects_invalid_urls
    INVALID_HTTPS_URLS.each do |url|
      error = assert_raises ArgumentError, "Expected validate_https_url! to reject #{url.inspect}" do
        UriValidation.validate_https_url! url
      end
      assert_equal "Upload URL must be a valid https URL", error.message
    end
  end

  def test_validate_https_url_bang_custom_message
    error = assert_raises ArgumentError do
      UriValidation.validate_https_url! "http://example.com", message: "Custom error"
    end
    assert_equal "Custom error", error.message
  end

  def test_validate_request_uri_allows_relative_paths
    ALLOWED_RELATIVE_REQUEST_URIS.each do |uri|
      result = UriValidation.validate_request_uri! uri
      if uri.nil?
        assert_nil result
      else
        assert_equal uri, result, "Expected validate_request_uri! to preserve #{uri.inspect}"
      end
    end
  end

  def test_validate_request_uri_allows_and_normalizes_https_urls
    assert_equal "https://other.host/upload?id=1",
                 UriValidation.validate_request_uri!("https://other.host/upload?id=1")
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.validate_request_uri!("HTTPS://other.host/upload?Id=AbC")
    assert_equal "https://other.host/café",
                 UriValidation.validate_request_uri!("https://other.host/café")
    assert_equal "https://other.host/caf\xC3\xA9".b,
                 UriValidation.validate_request_uri!("https://other.host/caf\xC3\xA9".b)
    assert_equal "https://[::1]:8443/u",
                 UriValidation.validate_request_uri!("https://[::1]:8443/u")
    assert_equal "https://other.host/upload",
                 UriValidation.validate_request_uri!(URI("https://other.host/upload"))
  end

  def test_validate_request_uri_rejects_downgrade_and_invalid_uris
    REJECTED_REQUEST_URIS.each do |uri|
      error = assert_raises ArgumentError, "Expected validate_request_uri! to reject #{uri.inspect}" do
        UriValidation.validate_request_uri! uri
      end
      assert_equal UriValidation::INVALID_OR_NON_HTTPS_MESSAGE, error.message
    end
  end
end
