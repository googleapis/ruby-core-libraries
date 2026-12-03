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
    "https://[::1]:8443/u",
    URI("https://other.host/upload?id=1")
  ].freeze

  INVALID_HTTPS_URLS = [
    nil,
    "",
    "http://127.0.0.1:8080/s",
    "HTTP://127.0.0.1:8080/s",
    "ftp://example.com/a",
    "//other.host/upload",
    "/v1/files",
    "files:upload",
    "https:/evil.example/s",
    "https://:443/",
    "https://[invalid",
    "https://other.host/café",
    "https://other.host/u".encode(Encoding::UTF_16LE),
    " https://other.host/u",
    "https://good.example/s, http://evil.example/s",
    "https://good.example/s?a=1\r\nb=2",
    URI("http://127.0.0.1:8080/s")
  ].freeze

  ALLOWED_RELATIVE_REQUEST_URIS = [
    nil,
    "",
    "/v1/files",
    "/v1/files:upload",
    "./v1/files",
    "../v1/files",
    "v1/files",
    "v1/files:upload",
    "files:upload"
  ].freeze

  REJECTED_REQUEST_URIS = [
    "http://127.0.0.1:8080/s",
    "HTTP://127.0.0.1:8080/s",
    "http:/evil.example/s",
    "http:opaque",
    "ftp://example.com/a",
    "ftp:evil",
    "custom://example.com/s",
    "//other.host/upload",
    " //other.host/upload",
    " http://other.host/u",
    "https:/evil.example/s",
    "https://other.host/u ",
    "https://other.host/\xFF".b.force_encoding(Encoding::UTF_8),
    "https://other.host/u".encode(Encoding::UTF_16LE),
    URI("http://127.0.0.1:8080/s")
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

  def test_validate_https_url_bang_returns_url_with_lowercase_scheme
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.validate_https_url!("HTTPS://other.host/upload?Id=AbC")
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

  def test_validate_request_uri_allows_https_urls_and_lowercases_scheme
    assert_equal "https://other.host/upload?id=1",
                 UriValidation.validate_request_uri!("https://other.host/upload?id=1")
    assert_equal "https://other.host/upload?Id=AbC",
                 UriValidation.validate_request_uri!("HTTPS://other.host/upload?Id=AbC")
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
