# Copyright 2022 Google LLC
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
require "gapic/rest"

class ClientStubTest < ClientStubTestBase
  ENDPOINT = "google.example.com"
  CREDENTIALS = :dummy_credentials
  STANDARD_HEADER = { "Content-Type" => "application/json" }

  FakeOptions = ::Struct.new :timeout

  FakeRequest = ::Struct.new :params, :body, :headers, :options do
    def initialize
      self.options = FakeOptions.new
      self.headers = {}
    end

    def self.default
      req = FakeRequest.new
      req.headers = STANDARD_HEADER.dup
      req
    end
  end

  def expect_connection client_stub, verb, uri, req
    mock = ::Minitest::Mock.new
    client_stub.instance_variable_set :@connection, mock
    mock.expect verb, nil do |actual_uri, &block|
      actual_req = FakeRequest.default
      block.call actual_req
      uri == actual_uri && req == actual_req
    end
  end

  def test_make_get_request_simple
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    mock = expect_connection client_stub, :get, "/foo", expected_req
    client_stub.make_get_request uri: "/foo"
    mock.verify
  end

  def test_make_get_request_with_params
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    expected_req.params = {"Foo" => "bar"}
    mock = expect_connection client_stub, :get, "/foo", expected_req
    client_stub.make_get_request uri: "/foo", params: {"Foo" => "bar"}
    mock.verify
  end

  def test_make_get_request_with_numeric_enums
    client_stub = make_client_stub numeric_enums: true
    expected_req = FakeRequest.default
    expected_req.params = {"$alt" => "json;enum-encoding=int"}
    mock = expect_connection client_stub, :get, "/foo", expected_req
    client_stub.make_get_request uri: "/foo"
    mock.verify
  end

  def test_make_get_request_with_numeric_enums_and_existing_alt_param
    client_stub = make_client_stub numeric_enums: true
    expected_req = FakeRequest.default
    expected_req.params = {"Foo" => "bar", "$alt" => "json;enum-encoding=int"}
    mock = expect_connection client_stub, :get, "/foo", expected_req
    client_stub.make_get_request uri: "/foo", params: {"Foo" => "bar", "$alt" => "json"}
    mock.verify
  end

  def test_make_delete_request_simple
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    mock = expect_connection client_stub, :delete, "/foo", expected_req
    client_stub.make_delete_request uri: "/foo"
    mock.verify
  end

  def test_make_patch_request_simple
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    expected_req.body = "hello"
    mock = expect_connection client_stub, :patch, "/foo", expected_req
    client_stub.make_patch_request uri: "/foo", body: "hello"
    mock.verify
  end

  def test_make_post_request_simple
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    expected_req.body = "hello"
    mock = expect_connection client_stub, :post, "/foo", expected_req
    client_stub.make_post_request uri: "/foo", body: "hello"
    mock.verify
  end

  def test_make_put_request_simple
    client_stub = make_client_stub
    expected_req = FakeRequest.default
    expected_req.body = "hello"
    mock = expect_connection client_stub, :put, "/foo", expected_req
    client_stub.make_put_request uri: "/foo", body: "hello"
    mock.verify
  end

  def test_default_universe_domain
    client_stub = ::Gapic::Rest::ClientStub.new endpoint_template: "myservice.$UNIVERSE_DOMAIN$",
                                                credentials: :dummy_credentials
    assert_equal "googleapis.com", client_stub.universe_domain
    assert_equal "myservice.googleapis.com", client_stub.endpoint
  end

  def test_custom_universe_domain
    client_stub = ::Gapic::Rest::ClientStub.new universe_domain: "myuniverse.com",
                                                endpoint_template: "myservice.$UNIVERSE_DOMAIN$",
                                                credentials: :dummy_credentials
    assert_equal "myuniverse.com", client_stub.universe_domain
    assert_equal "myservice.myuniverse.com", client_stub.endpoint
  end

  def test_universe_domain_env
    old_domain = ENV["GOOGLE_CLOUD_UNIVERSE_DOMAIN"]
    ENV["GOOGLE_CLOUD_UNIVERSE_DOMAIN"] = "myuniverse.com"
    begin
      client_stub = ::Gapic::Rest::ClientStub.new endpoint_template: "myservice.$UNIVERSE_DOMAIN$",
                                                  credentials: :dummy_credentials
      assert_equal "myuniverse.com", client_stub.universe_domain
      assert_equal "myservice.myuniverse.com", client_stub.endpoint
    ensure
      ENV["GOOGLE_CLOUD_UNIVERSE_DOMAIN"] = old_domain
    end
  end

  def test_endpoint_override
    client_stub = ::Gapic::Rest::ClientStub.new universe_domain: "myuniverse.com",
                                                endpoint_template: "myservice.$UNIVERSE_DOMAIN$",
                                                endpoint: "myservice.otheruniverse.com",
                                                credentials: :dummy_credentials
    assert_equal "myuniverse.com", client_stub.universe_domain
    assert_equal "myservice.otheruniverse.com", client_stub.endpoint
  end

  FakeCredentials = Class.new Google::Auth::Credentials do
    def initialize universe_domain: nil
      @custom_universe_domain = universe_domain || "googleapis.com"
    end

    def updater_proc
      ->{}
    end
    
    def universe_domain
      @custom_universe_domain
    end
  end

  def test_universe_domain_credentials_mismatch
    creds = FakeCredentials.new universe_domain: "myuniverse.com"
    assert_raises Gapic::UniverseDomainMismatch do
      ::Gapic::Rest::ClientStub.new endpoint_template: "myservice.$UNIVERSE_DOMAIN$",
                                    credentials: creds
    end
  end

  def test_log_request_retains_valid_utf8_under_1kib
    recording = RecordingLogger.new
    client_stub = ::Gapic::Rest::ClientStub.new endpoint: "google.example.com",
                                                credentials: :dummy_credentials,
                                                logger: recording
    payload = '{"hello":"world"}'
    client_stub.send :log_request, "MyMethod", "req-1", 1, payload, { "x-test" => "val" }

    debug_entry = recording.entries.find { |e| e.severity == Logger::DEBUG }
    refute_nil debug_entry
    assert_equal payload, debug_entry.message.fields["request"]
  end

  def test_log_request_abridges_body_over_1kib
    recording = RecordingLogger.new
    client_stub = ::Gapic::Rest::ClientStub.new endpoint: "google.example.com",
                                                credentials: :dummy_credentials,
                                                logger: recording
    payload = "A" * 1025
    expected_prefix = ("A" * 32).unpack1 "H*"
    client_stub.send :log_request, "MyMethod", "req-1", 1, payload, {}

    debug_entry = recording.entries.find { |e| e.severity == Logger::DEBUG }
    refute_nil debug_entry
    assert_equal "<1025 bytes, first 32: #{expected_prefix}>", debug_entry.message.fields["request"]
  end

  def test_log_request_abridges_invalid_utf8_body
    recording = RecordingLogger.new
    client_stub = ::Gapic::Rest::ClientStub.new endpoint: "google.example.com",
                                                credentials: :dummy_credentials,
                                                logger: recording
    payload = "\xFF\xFE\x00\x01binary".b
    expected_prefix = payload.unpack1 "H*"
    client_stub.send :log_request, "MyMethod", "req-1", 1, payload, {}

    debug_entry = recording.entries.find { |e| e.severity == Logger::DEBUG }
    refute_nil debug_entry
    assert_equal "<10 bytes, first 32: #{expected_prefix}>", debug_entry.message.fields["request"]
  end

  def test_https_stub_rejects_downgrade_uris_without_calling_faraday
    downgrade_uris = [
      "http://127.0.0.1:8080/v1/items",
      "HTTP://127.0.0.1:8080/v1/items",
      "http:/evil.example/v1/items",
      "http:opaque",
      "ftp://example.com/file",
      "//other.host/v1/items",
      " https://other.host/v1/items",
      URI("http://127.0.0.1:8080/v1/items")
    ]

    downgrade_uris.each do |uri|
      client_stub = make_client_stub
      mock = ::Minitest::Mock.new
      client_stub.instance_variable_set :@connection, mock

      assert_raises ArgumentError, "Expected https stub to reject #{uri.inspect}" do
        client_stub.make_get_request uri: uri
      end
      mock.verify
    end
  end

  def test_https_stub_allows_relative_paths_including_aip_custom_methods
    ["/v1/items", "files:upload", "files:café"].each do |uri|
      client_stub = make_client_stub
      expected_req = FakeRequest.default
      mock = expect_connection client_stub, :post, uri, expected_req
      client_stub.make_post_request uri: uri
      mock.verify
    end
  end

  def test_https_stub_allows_cross_host_https_and_normalizes_uppercase_scheme
    [
      ["https://other.host/v1/items", "https://other.host/v1/items"],
      ["https://other.host/café", "https://other.host/café"],
      ["HTTPS://other.host/v1/items?Id=AbC", "https://other.host/v1/items?Id=AbC"]
    ].each do |input_uri, expected_uri|
      client_stub = make_client_stub
      expected_req = FakeRequest.default
      mock = expect_connection client_stub, :get, expected_uri, expected_req
      client_stub.make_get_request uri: input_uri
      mock.verify
    end
  end

  def test_http_emulator_stub_allows_http_requests
    client_stub = ::Gapic::Rest::ClientStub.new endpoint: "http://127.0.0.1:9000",
                                                credentials: :dummy_credentials
    refute client_stub.https_endpoint?

    expected_req = FakeRequest.default
    mock = expect_connection client_stub, :post, "http://127.0.0.1:9000/upload", expected_req
    client_stub.make_post_request uri: "http://127.0.0.1:9000/upload"
    mock.verify
  end

  def test_initialize_normalizes_endpoint_scheme_case_insensitively
    http_stub = ::Gapic::Rest::ClientStub.new endpoint: "HTTP://127.0.0.1:9000/",
                                              credentials: :dummy_credentials
    refute http_stub.https_endpoint?
    assert_equal "http", http_stub.instance_variable_get(:@connection).url_prefix.scheme
    expected_req = FakeRequest.default
    mock = expect_connection http_stub, :get, "http://127.0.0.1:9000/v1/items", expected_req
    http_stub.make_get_request uri: "http://127.0.0.1:9000/v1/items"
    mock.verify

    https_stub = ::Gapic::Rest::ClientStub.new endpoint: "HTTPS://google.example.com/",
                                               credentials: :dummy_credentials
    assert https_stub.https_endpoint?
    assert_equal "https", https_stub.instance_variable_get(:@connection).url_prefix.scheme
    strict_mock = ::Minitest::Mock.new
    https_stub.instance_variable_set :@connection, strict_mock
    assert_raises ArgumentError do
      https_stub.make_get_request uri: "http://127.0.0.1:9000/v1/items"
    end
    strict_mock.verify
  end

  def test_initialize_respects_url_prefix_mutations_in_yield_block
    downgraded_stub = ::Gapic::Rest::ClientStub.new endpoint: "https://google.example.com",
                                                    credentials: :dummy_credentials do |conn|
      conn.url_prefix = "http://127.0.0.1:9000"
    end
    refute downgraded_stub.https_endpoint?
    expected_req = FakeRequest.default
    mock = expect_connection downgraded_stub, :get, "http://127.0.0.1:9000/v1/items", expected_req
    downgraded_stub.make_get_request uri: "http://127.0.0.1:9000/v1/items"
    mock.verify

    upgraded_stub = ::Gapic::Rest::ClientStub.new endpoint: "http://127.0.0.1:9000",
                                                  credentials: :dummy_credentials do |conn|
      conn.url_prefix = "https://google.example.com"
    end
    assert upgraded_stub.https_endpoint?
    strict_mock = ::Minitest::Mock.new
    upgraded_stub.instance_variable_set :@connection, strict_mock
    assert_raises ArgumentError do
      upgraded_stub.make_get_request uri: "http://127.0.0.1:9000/v1/items"
    end
    strict_mock.verify
  end
end
