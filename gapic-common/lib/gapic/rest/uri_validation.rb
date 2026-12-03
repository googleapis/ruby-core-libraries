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

require "uri"

module Gapic
  module Rest
    ##
    # @private
    # Internal URI scheme validation helpers used to prevent `https://` to non-`https`
    # scheme downgrades in {ClientStub} and {Gapic::ResumableUpload}.
    #
    module UriValidation
      # @private
      NON_HTTPS_OPAQUE_SCHEMES = ["http", "ftp", "file", "javascript", "data", "ws", "wss"].freeze

      # @private
      SCHEME_PREFIX = /\A([a-z][a-z0-9+.-]*):/i

      # @private
      SCHEME_WITH_SLASH = %r{\A[a-z][a-z0-9+.-]*:/}i

      # @private
      PROTOCOL_RELATIVE = %r{\A\s*//}

      # @private
      LEADING_WS_SCHEME = /\A\s+[a-z][a-z0-9+.-]*:/i

      # @private
      WHITESPACE_OR_CONTROL = /[\x00-\x20\x7f]/

      # @private
      INVALID_OR_NON_HTTPS_MESSAGE = "Refusing to send a request for an https endpoint to an invalid or non-https URI"

      class << self
        ##
        # @private
        # Returns whether `uri` is an absolute `https://` URL with a non-empty host and no whitespace or
        # control characters.
        #
        # @param uri [String, URI, nil] Candidate URL
        # @return [Boolean]
        def valid_https_url? uri
          !https_url(uri).nil?
        end

        ##
        # @private
        # Validates that `uri` is an absolute `https://` URL and returns it as `URI` normalizes it, with a
        # lowercase scheme.
        #
        # @param uri [String, URI, nil] Candidate URL
        # @param message [String] Error message on failure
        # @return [String] Normalized `https://` URL string
        # @raise [ArgumentError] If `uri` is not a valid absolute `https://` URL
        def validate_https_url! uri, message: "Upload URL must be a valid https URL"
          https_url(uri) || raise(::ArgumentError, message)
        end

        ##
        # @private
        # Validates a request URI for an `https://` endpoint, permitting relative RPC paths
        # (including AIP custom methods such as `"files:upload"`) and valid `https://` URLs
        # while rejecting non-`https` schemes, protocol-relative URLs, malformed `https` URIs,
        # and leading-whitespace scheme URIs.
        #
        # @param uri [String, URI, nil] Request URI
        # @return [String, URI, nil] `uri`, or the normalized string if it is an `https://` URL
        # @raise [ArgumentError] If `uri` would downgrade or misroute an `https://` request
        def validate_request_uri! uri
          return uri if uri.nil?

          uri_str = uri.to_s
          raise ::ArgumentError, INVALID_OR_NON_HTTPS_MESSAGE unless valid_ascii_compatible? uri_str
          raise ::ArgumentError, INVALID_OR_NON_HTTPS_MESSAGE if unsafe_prefix? uri_str

          scheme = uri_str[SCHEME_PREFIX, 1]&.downcase
          return uri if scheme.nil?
          return validate_https_url! uri_str, message: INVALID_OR_NON_HTTPS_MESSAGE if scheme == "https"

          raise ::ArgumentError, INVALID_OR_NON_HTTPS_MESSAGE if non_https_scheme? uri_str, scheme

          uri
        end

        private

        ##
        # @private
        # @param uri [String, URI, nil] Candidate URL
        # @return [String, nil] The normalized URL, or `nil` if `uri` is not a valid `https://` URL
        def https_url uri
          uri_str = uri.to_s
          parsed = ::URI::RFC3986_PARSER.parse uri_str
          return unless parsed.is_a?(::URI::HTTPS) && !parsed.host.to_s.empty?

          # `URI` accepts control characters in a query and drops or escapes them.
          parsed.to_s unless WHITESPACE_OR_CONTROL.match? uri_str
        rescue ::URI::InvalidURIError
          nil
        end

        ##
        # @private
        # @param uri_str [String]
        # @return [Boolean]
        def valid_ascii_compatible? uri_str
          uri_str.encoding.ascii_compatible? && uri_str.valid_encoding?
        end

        ##
        # @private
        # @param uri_str [String]
        # @return [Boolean]
        def unsafe_prefix? uri_str
          PROTOCOL_RELATIVE.match?(uri_str) || LEADING_WS_SCHEME.match?(uri_str)
        end

        ##
        # @private
        # @param uri_str [String]
        # @param scheme [String] Lowercased scheme name
        # @return [Boolean]
        def non_https_scheme? uri_str, scheme
          SCHEME_WITH_SLASH.match?(uri_str) || NON_HTTPS_OPAQUE_SCHEMES.include?(scheme)
        end
      end
    end
  end
end
