# Encodes an array of {Camel::Message} objects into the OpenAI
# `/v1/chat/completions` wire format.
#
# Each message is transformed so that `content` is always a **parts
# array** (`[{type: 'text', ...}, {type: 'image_url', ...}]`), even
# when no images are present. The uniform shape allows callers to
# attach `prompt_cache_breakpoint` metadata to specific text blocks
# without branching on whether images exist.
#
# Storage-only fields (`thinking`, `tool_name`, `images` as a separate
# key) are dropped; images are folded into the content parts array via
# {Camel::Image#data_url}.
#
# @example
#   encoder = Camel::MessageEncoder.new(
#     Camel::Message.new(role: 'user', content: 'hi'),
#     Camel::Message.new(
#       role: 'user', content: 'see this',
#       images: Camel::Image.for_filename('cat.png')
#     )
#   )
#   encoder.perform
#   # => [
#   #   { role: 'user',
#   #     content: [{ type: 'text', text: 'hi' }] },
#   #   { role: 'user',
#   #     content: [
#   #       { type: 'text', text: 'see this' },
#   #       { type: 'image_url', image_url: { url: 'data:image/png;base64,...' } }
#   #     ] }
#   # ]
class Camel::MessageEncoder
  # Initializes the encoder with an array of {Camel::Message} objects.
  #
  # Accepts a single {Camel::Message} or an `Array` of them; a scalar
  # is wrapped via `Array()`.
  #
  # @param messages [ Camel::Message, Array<Camel::Message> ] the
  #   messages to encode
  def initialize(messages)
    @messages = Array(messages)
  end

  # Encodes all messages into the OpenAI wire format.
  #
  # For each message the output hash contains:
  #
  # - `role` — passed through unchanged.
  # - `content` — always a parts array. Text first, then one
  #   `{type: 'image_url', image_url: {url:}}` part per image.
  # - `tool_calls` — the tool calls array, or omitted (via
  #   `Hash#compact` + `full?`) when empty/nil.
  #
  # `thinking`, `tool_name`, and the `images` key are **not** emitted;
  # they are storage-only fields.
  #
  # @return [ Array<Hash> ] the encoded messages, ready to be assigned
  #   to the `:messages` key of the request body
  def perform
    @messages.map do |message|
      content = [
        {
          type: 'text',
          text: message.content.to_s,
        }
      ]
      Array(message.images).each do |image|
        content << {
          type:      'image_url',
          image_url: { url: image.data_url }
        }
      end
      result = {
        role:    message.role,
        content:    ,
      }
      if message.tool_calls&.full?
        result[:tool_calls] = message.tool_calls.map do |tc|
          tc = tc.dup
          tc[:type] ||= 'function'
          tc
        end
      end
      if message.role == 'tool'
        result[:tool_call_id] = message.tool_call_id if message.tool_call_id
        result[:name]         = message.tool_name    if message.tool_name
      end
      result.compact
    end
  end
end
