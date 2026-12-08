# Shared body-serialization helpers for OpenAI-compatible chat endpoints.
#
# Included by {Camel::Commands::Chat} and {Camel::Commands::Generate}
# to fold the `options:` container into the top-level request body and
# to map `think:` into `chat_template_kwargs` for the Jinja template.
module Camel::BodyMapper
  # Map `@think` to the provider-appropriate wire format.
  #
  # String aliases +enabled+/+disabled+ normalize to +true+/+false+
  # before provider branching, so both dialects accept them.
  #
  # **llama** dialect (default, llama.cpp / llama-swap):
  #   +nil+    → omit (model decides whether to think)
  #   +false+  → { chat_template_kwargs: { enable_thinking: false } }
  #   +true+   → { chat_template_kwargs: { enable_thinking: true } }
  #   +"high"+ → { chat_template_kwargs: { enable_thinking: true,
  #              reasoning_effort: "high" } }
  #
  # **openai** dialect (OpenAI Chat Completions):
  #   +nil+    → omit
  #   +false+  → omit (model default; no OpenAI-wide "off" value)
  #   +true+   → { reasoning_effort: "high" }
  #   +"high"+ → { reasoning_effort: "high" }
  def serialize_think!(body)
    return if @think.nil?
    @think = case @think
             when 'enabled'  then true
             when 'disabled' then false
             else @think
             end
    provider = @client&.provider || 'llama'

    case provider
    when 'openai'
      unless @think == false
        body[:reasoning_effort] =
          @think.is_a?(String) ? @think : 'high'
      end
    else
      if @think == false
        body[:chat_template_kwargs] = { enable_thinking: false }
      else
        kwargs = { enable_thinking: true }
        kwargs[:reasoning_effort] = @think if @think.is_a?(String)
        body[:chat_template_kwargs] = kwargs
      end
    end
  end

  # Fold `@options` (an {Camel::Options} or a Hash) into the top-level
  # `body`. OpenAI's /v1/chat/completions accepts sampling params as flat
  # request keys, not as a nested `options` object.
  def flatten_options!(body)
    return if @options.nil?
    body.merge!(@options.is_a?(Hash) ? @options : @options.as_json)
  end

  # Normalizes +messages+ to an array of {Camel::Message} (via
  # {Camel::Message.cast}) and routes them through
  # {Camel::MessageEncoder}, which folds images into content-parts
  # and drops storage-only fields (+thinking+, +tool_name+).
  def encode_messages(messages)
    messages =
      if messages.respond_to?(:to_hash)
        [ Camel::Message.cast(messages) ]
      elsif messages.respond_to?(:to_ary)
        messages.to_ary.map { Camel::Message.cast(_1) }
      else
        raise ArgumentError, "Cannot encode object of type #{messages.class}"
      end
    Camel::MessageEncoder.new(messages).perform
  end
end
