# A command class that represents the embeddings API endpoint for Camel.
#
# This class is used to interact with the Camel API's embeddings endpoint, which
# generates embeddings for text input using a specified model. It inherits from
# the base command structure and provides the necessary functionality to execute
# embedding requests for generating vector representations of text.
#
# Accepts a single String or an Array of Strings (batch) as input, matching the
# OpenAI /v1/embeddings request shape.
#
# @example Generating an embedding for a single prompt
#   embeddings = camel.embeddings(
#     model: 'qwen3-embedding', input: 'The sky is blue'
#   )
#
# @example Generating embeddings for a batch of inputs
#   embeddings = camel.embeddings(
#     model: 'qwen3-embedding', input: %w[a b c]
#   )
class Camel::Commands::Embeddings
  include Camel::DTO

  # The path method returns the API endpoint path for embeddings requests.
  #
  # @return [ String ] the API endpoint path '/v1/embeddings' for embeddings
  #   requests
  def self.path
    '/v1/embeddings'
  end

  # The initialize method sets up a new instance with streaming disabled.
  #
  # @param model [ String ] the name of the model to use for embeddings
  # @param input [ String, Array<String> ] the text to embed (single or batch)
  # @param options [ Camel::Options, nil ] optional configuration parameters
  # @param dimensions [ Integer, nil ] number of dimensions for the embedding
  def initialize(model:, input:, options: nil, dimensions: nil)
    @model, @input, @options, @dimensions, @stream =
      model, input, options, dimensions, false
  end

  # @return [ String ] the model name used by the command instance
  attr_reader :model

  # @return [ String, Array<String> ] the text to embed (single or batch)
  attr_reader :input

  # @return [ Camel::Options, nil ] optional configuration parameters
  attr_reader :options

  # @return [ Integer, nil ] number of dimensions for the embedding
  attr_reader :dimensions

  # @return [ FalseClass ] streaming flag (always false for embeddings)
  attr_reader :stream

  # @attr_writer [ Camel::Client ] the assigned client instance
  attr_writer :client

  # The perform method executes the command request using the given handler.
  #
  # @param handler [ Camel::Handler ] the handler responsible for processing
  #   the API response
  #
  # @return [ self ] the current instance after initiating the request
  def perform(handler)
    @client.request(method: :post, path: self.class.path, body: to_json, stream:, handler:)
  end
end
