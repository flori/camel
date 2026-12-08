# A module that provides URL normalization for the Camel base URL.
#
# This module is extended into the Camel namespace, making
# +Camel.base_url+ the public entry point for resolving a
# user-supplied host specification into a fully-qualified
# {URI} suitable for HTTP(S) communication with an Camel server.
#
# @example Resolving a bare host:port
#   Camel.base_url('127.0.0.1:9292')
#   # => #<URI::HTTP http://127.0.0.1:9292>
#
# @example Resolving a fully-qualified URL (unchanged)
#   Camel.base_url('https://mybox:9292/v1')
#   # => #<URI::HTTPS https://mybox:9292/v1>
module Camel::BaseURL
  # Normalizes a base URL specification into a {URI} object.
  #
  # Accepts either a {URI} instance or a String. If the String
  # does not contain an explicit +http://+ or +https://+ scheme,
  # one is prepended automatically.
  #
  # @param spec [URI, String] the host specification or full URL
  # @param fallback [Boolean] when true (default), a missing or
  #   unrecognized scheme triggers an automatic +http://+ prepend.
  #   When false, unrecognized schemes return +nil+.
  # @return [URI, nil] the normalized URI, or +nil+ if +fallback+
  #   is false and the scheme is not http/https.
  #
  # @example Bare IP:port (scheme prepended)
  #   base_url('127.0.0.1:9292')
  #   # => #<URI::HTTP http://127.0.0.1:9292>
  #
  # @example Fully-qualified URL (passed through)
  #   base_url('https://mybox:9292/v1')
  #   # => #<URI::HTTPS https://mybox:9292/v1>
  def base_url(spec, fallback: true)
    uri = nil
    begin
      uri = spec.is_a?(URI) ? spec : URI.parse(spec)
    rescue URI::InvalidURIError
      if fallback
        return base_url('http://%s' % spec, fallback: false)
      else
        return
      end
    end
    case
    when uri&.scheme =~ /\Ahttps?\z/
      uri
    when fallback
      base_url('http://%s' % spec, fallback: false)
    end
  end
end
