require 'json/generic_object'

# A subclass of JSON::GenericObject that represents responses from the Camel API.
#
# This class serves as a specialized response object that extends
# JSON::GenericObject to provide structured access to API response data. It
# maintains the ability to convert to JSON format while preserving the response
# data in a hash-like structure.
#
# @example Accessing response data
#   response = Camel::Response.new(key: 'value')
#   response[:key] # => 'value'
class Camel::Response < JSON::GenericObject
  # A backwards-compatible alias for the message's content string.
  #
  # The OpenAI wire protocol nests the assistant's reply under
  # `message.content`, but the legacy Ollama client exposed it as a
  # top-level `response` field. This method bridges that gap so that
  # downstream consumers (e.g. `camel_chat` handlers) can continue to
  # read `.response` without modification.
  #
  # @example Reading the assistant's reply
  #   resp = camel.generate(model: 'tiny', prompt: 'Hello')
  #   resp.response # => 'Hi there! ...'
  #
  # @return [String, nil] the message content, or nil for the first
  #   stream chunk (role announcement, no content yet) and for
  #   non-chat responses (models, embeddings, etc.)
  def response
    message&.content
  end

  # The as_json method converts the object's attributes into a JSON-compatible hash.
  #
  # This method gathers all defined attributes of the object and constructs a
  # hash representation, excluding any nil values or empty collections.
  #
  # @note This removes "json_class" attribute from hash for responses.
  #
  # @param ignored [ Array ] ignored arguments
  # @return [ Hash ] a hash containing the object's non-nil and non-empty attributes
  def as_json(*ignored)
    to_hash
  end
end
