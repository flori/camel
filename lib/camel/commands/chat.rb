# A command class that represents the OpenAI chat completions endpoint.
#
# Maps to OpenAI's /v1/chat/completions. Accepts standard OpenAI
# request parameters (via `options:`) plus `think:` for llama.cpp's
# `chat_template_kwargs`.
#
# @example Initiating a chat conversation
#   messages = [{ role: 'user', content: 'Hello' }]
#   camel.chat(model: 'tiny', stream: true, messages:)
#
# @example With sampling parameters
#   camel.chat(model: 'tiny', messages:,
#              options: Camel::Options.new(temperature: 0.7, max_tokens: 128))
#
# @example With thinking mode
#   camel.chat(model: 'tiny', messages:, think: 'high')
class Camel::Commands::Chat
  include Camel::DTO
  include Camel::BodyMapper

  # @return [ String ] the API endpoint path
  def self.path
    '/v1/chat/completions'
  end

  # @param model [ String ] the model identifier
  # @param messages [ Array<Hash>, Hash, Array<Camel::Message> ]
  #   conversation history
  # @param tools [ Array<Hash>, Array<Camel::Tool>, nil ]
  #   function-calling tool definitions
  # @param stream [ TrueClass, FalseClass, nil ] enable streaming
  # @param think [ Boolean, String, nil ] llama.cpp thinking mode
  # @param options [ Camel::Options, Hash, nil ] OpenAI sampling params
  def initialize(model:, messages:, tools: nil, stream: nil,
                 think: nil, options: nil)
    @model    = model
    @messages = encode_messages(messages)
    @tools    = as_array_of_hashes(tools)
    @stream   = stream
    @think    = think
    @options  = options
  end

  attr_reader :model, :messages, :tools, :stream, :think, :options

  attr_writer :client

  # @return [ Hash ] the OpenAI request body
  def as_json(*_ignored)
    body = super
    body.delete(:think)
    body.delete(:options)
    flatten_options!(body)
    serialize_think!(body)
    body
  end

  # @param handler [ Camel::Handler ]
  # @return [ self ]
  def perform(handler)
    @client.request(method: :post, path: self.class.path,
                    body: to_json, stream:, handler:)
  end
end
