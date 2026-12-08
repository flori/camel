# A command class that represents text generation via OpenAI's
# /v1/chat/completions endpoint.
#
# A convenience wrapper: takes a plain `prompt:` (and optional
# `system:`) and serializes them into a single- or two-message
# chat request. Accepts OpenAI sampling params (via `options:`)
# plus `think:` for llama.cpp's `chat_template_kwargs`.
#
# @example Basic generation
#   camel.generate(model: 'tiny', prompt: 'Why is the sky blue?')
#
# @example With system prompt
#   camel.generate(model: 'tiny', prompt: 'Why is the sky blue?',
#                  system: 'Answer briefly.')
#
# @example Streaming with thinking
#   camel.generate(model: 'tiny', prompt: 'Solve 2+2',
#                  stream: true, think: true)
class Camel::Commands::Generate
  include Camel::DTO
  include Camel::BodyMapper

  # @return [ String ] the API endpoint path
  def self.path
    '/v1/chat/completions'
  end

  # @param model [ String ] the model identifier
  # @param prompt [ String ] the user prompt
  # @param system [ String, nil ] optional system message
  # @param images [ Array<Camel::Image>, nil ] images to attach
  # @param stream [ TrueClass, FalseClass, nil ] enable streaming
  # @param think [ Boolean, String, nil ] llama.cpp thinking mode
  # @param options [ Camel::Options, Hash, nil ] OpenAI sampling params
  def initialize(model:, prompt:, system: nil, images: nil,
                 stream: nil, think: nil, options: nil)
    @model   = model
    @prompt  = prompt
    @system  = system
    @images  = images
    @stream  = stream
    @think   = think
    @options = options
  end

  attr_reader :model, :prompt, :system, :images, :stream, :think, :options

  attr_writer :client

  # @return [ Hash ] the OpenAI request body with `messages`
  #   built from `prompt` and optional `system`; images are
  #   folded into the user message's content parts via MessageEncoder
  def as_json(*_ignored)
    body = { model: @model }
    messages = []
    @system and messages << { role: 'system', content: @system }
    @prompt and messages << { role: 'user', content: @prompt, images: @images.full? }
    messages = encode_messages(messages)
    body[:messages] = messages
    body[:stream] = @stream unless @stream.nil?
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
