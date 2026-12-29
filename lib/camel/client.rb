# A class that serves as the main entry point for interacting with the Camel API.
#
# The Client class provides methods to communicate with an Camel server, handling
# various API endpoints such as chat, generate, create, and model management commands.
# It manages configuration settings like base URL, timeouts, and output streams,
# and supports different response handlers for processing API results.
#
# @example Initializing a client with a base URL
#   client = Camel::Client.new(base_url: 'http://localhost:9292')
#
# @example Configuring a client using a configuration object
#   config = Camel::Client::Config[base_url: 'http://localhost:9292']
#   client = Camel::Client.configure_with(config)
class Camel::Client
end
require 'camel/client/doc'
require 'camel/client/command'
require 'camel/client/configuration/config'

class Camel::Client
  extend Tins::Annotate
  include Camel::Handlers
  include Camel::Client::Configuration
  include Camel::Client::Command

  annotate :doc

  # The initialize method sets up a new client instance with the specified configuration parameters.
  #
  # This method is responsible for initializing a new Camel::Client instance by processing
  # various configuration options including the base URL, output stream, timeouts, and debug settings.
  # It handles default values for the base URL by falling back to an environment variable,
  # validates that the base URL is a valid HTTP or HTTPS URI, and extracts SSL verification
  # settings from query parameters. The method also sets up instance variables for all
  # configuration options, making them available for use in subsequent client operations.
  #
  # @param base_url [ String, nil ] the base URL of the Camel API endpoint, defaults to nil
  # @param api_key  [ String, nil ] the API key for the Camel API, defaults to nil
  # @param output [ IO ] the output stream to be used for handling responses, defaults to $stdout
  # @param connect_timeout [ Integer, nil ] the connection timeout value in seconds, defaults to nil
  # @param read_timeout [ Integer, nil ] the read timeout value in seconds, defaults to nil
  # @param write_timeout [ Integer, nil ] the write timeout value in seconds, defaults to nil
  # @param debug [ Boolean, nil ] the debug flag indicating whether debug output is enabled, defaults to nil
  # @param user_agent [ String, nil ] the user agent string to be used for API requests, defaults to nil
  # @param provider [ String ] the provider dialect for think serialization,
  #   defaults to "llama" (emits `chat_template_kwargs`); "openai" emits
  #   top-level `reasoning_effort`
  def initialize(base_url: nil, provider: nil, api_key: nil, output: $stdout, connect_timeout: nil, read_timeout: nil, write_timeout: nil, debug: nil, user_agent: nil)
    base_url.nil? and base_url = ENV.fetch('CAMEL_URL') do
      raise ArgumentError,
        'missing :base_url parameter or CAMEL_URL environment variable'
    end
    base_url = URI(base_url)
    base_url.is_a?(URI::HTTP) || base_url.is_a?(URI::HTTPS) or
      raise ArgumentError, "require #{redact_uri(base_url)} to be http/https-URI"

    base_url, @ssl_verify_peer =
      extract_value_from_url(base_url, 'ssl_verify_peer', default: true, disabled: 'false')
    unless provider
      base_url, provider =
        extract_value_from_url(base_url, 'provider', default: 'llama')
    end

    @base_url, @api_key, @output, @connect_timeout, @read_timeout, @write_timeout, @debug, @user_agent, @provider =
      base_url, api_key, output, connect_timeout, read_timeout, write_timeout, debug, user_agent, provider
  end

  # The output attribute accessor allows reading and setting the output stream
  # used for handling responses and messages.
  #
  # @attr [ IO ] the output stream, typically $stdout, to which responses and
  #         messages are written
  attr_accessor :output

  # The base_url attribute reader returns the base URL used for making requests to the Camel API.
  #
  # @return [ URI ] the base URL configured for API requests
  attr_reader :base_url, :provider

  # The api_key attribute reader returns the API key used for authenticating
  # requests.
  #
  # @attr_reader :api_key
  attr_reader :api_key
  private :api_key

  # The ssl_verify_peer? method checks whether SSL peer verification is enabled.
  #
  # This method returns a boolean value indicating if the client should verify
  # the SSL certificate of the Camel server during communication. It converts
  # the internal SSL verification flag to a boolean value for easy checking.
  #
  # @return [ TrueClass, FalseClass ] true if SSL peer verification is enabled,
  #         false otherwise
  def ssl_verify_peer?
    !!@ssl_verify_peer
  end

  # Defines a command method with its associated command class and handlers.
  #
  # This is an example of Ruby's metaprogramming capabilities where we dynamically
  # create methods that delegate to specific command classes. The client supports
  # commands including chat, generate, models, show, embeddings, running, and
  # version.
  #
  # @example Generated command method
  #   client.chat(model: 'tiny', messages: [{role: 'user', content: 'Hello'}])
  command(:chat, default_handler: Single, stream_handler: Collector)

  command(:generate, default_handler: Single, stream_handler: Collector)

  command(:models, default_handler: Single)

  command(:show, default_handler: Single)

  command(:embeddings, default_handler: Single)

  command(:running, default_handler: Single)

  command(:version, default_handler: Single)

  # The commands method retrieves and sorts the documented commands available
  # in the client.
  #
  # This method extracts all command annotations from the class, sorts them by
  # their names, and returns an array containing only the command names in
  # alphabetical order.
  #
  # @return [ Array<String> ] an array of command names sorted alphabetically
  def commands
    doc_annotations.sort_by(&:first).transpose.last
  end

  doc Doc.new(:help)
  # The help method displays a list of available commands to the output stream.
  #
  # This method retrieves the sorted list of documented commands from the client
  # and outputs them as a comma-separated string to the configured output stream.
  # It is typically used to provide users with information about which commands
  # are available for execution through the client interface.
  def help
    @output.puts "Commands: %s" % commands.join(?,)
  end

  # The request method sends an HTTP request to the Camel API and processes
  # responses through a handler.
  #
  # This method constructs an HTTP request to the specified API endpoint,
  # handling both streaming and non-streaming responses. It manages different
  # HTTP status codes, including success (200), not found (404), and other
  # error cases. The method also includes comprehensive error handling for
  # network-related issues such as socket errors and timeouts.
  #
  # @param method [ Symbol ] the HTTP method to use for the request (:get, :post, :delete)
  # @param path [ String ] the API endpoint path to request
  # @param handler [ Camel::Handler ] the handler object responsible for processing API responses
  # @param body [ String, nil ] the request body content, if applicable
  # @param stream [ TrueClass, FalseClass, nil ] whether to enable streaming for the operation
  #
  # @return [ Camel::Client ] returns the client instance itself after initiating the request
  def request(method:, path:, handler:, body: nil, stream: nil)
    url = @base_url + path
    responses = Enumerator.new do |yielder|
      if stream
        buffer        = +''
        tool_call_acc = {}
        response_block = -> chunk, _remaining_bytes, _total_bytes do
          buffer << chunk
          while (idx = buffer.index(?\n))
            line, buffer = buffer.slice!(0..idx), buffer
            (response_line = parse_sse(line)) and
              yielder.yield accumulate_tool_calls(response_line, tool_call_acc)
          end
        end
        response = excon(url).send(method, headers:, body:, response_block:)
      else
        response = excon(url).send(method, headers:, body:)
      end

      error_body = stream ? buffer : response.body
      case response.status
      when 200
        response.body.each_line do |l|
          response_line = parse_json(l)
          response_line and yielder.yield normalize_openai(response_line)
        end
        if stream and remainder = buffer.full?(:strip)
          response_line = parse_sse(remainder + "\n") and
            yielder.yield accumulate_tool_calls(response_line, tool_call_acc)
        end
      when 400
        err   = parse_json(error_body)
        klass = case err&.error&.type
                when 'exceed_context_size_error'
                  Camel::Errors::ContextSizeExceededError
                when 'invalid_request_error'
                  if err&.error&.message =~ /\Amodel.*not found\z/
                    Camel::Errors::NotFoundError
                  else
                    Camel::Errors::BadRequestError
                  end
                else
                  Camel::Errors::BadRequestError
                end
        msg = "#{response.status} #{error_body.inspect}"
        if klass == Camel::Errors::ContextSizeExceededError
          raise klass.new(msg,
                          n_ctx:           err&.error&.n_ctx,
                          n_prompt_tokens: err&.error&.n_prompt_tokens)
        else
          raise klass, msg
        end
      when 404
        begin
          error_response = JSON.parse(error_body, object_class: JSON::GenericObject)
          if error_response.src == 'llama-swap' && error_response.error&.code == 'not_found'
            raise Camel::Errors::NotFoundError, error_response.message
          else
            raise Camel::Errors::EndpointNotFoundError, "#{response.status} #{error_body.inspect}"
          end
        rescue JSON::ParserError
          raise Camel::Errors::EndpointNotFoundError, "#{response.status} #{error_body.inspect}"
        end
      else
        raise Camel::Errors::Error, "#{response.status} #{error_body.inspect}"
      end
    end
    responses.each { |response| handler.call(response) }
    self
  rescue Excon::Errors::SocketError => e
    raise Camel::Errors::SocketError, "Caught #{e.class} #{e.message.inspect} for #{redact_uri(url).to_s.inspect}"
  rescue Excon::Errors::Timeout => e
    raise Camel::Errors::TimeoutError, "Caught #{e.class} #{e.message.inspect} for #{redact_uri(url).to_s.inspect}"
  rescue Excon::Error => e
    raise Camel::Errors::Error, "Caught #{e.class} #{e.message.inspect} for #{redact_uri(url).to_s.inspect}"
  end

  # The inspect method returns a string representation of the client instance.
  #
  # This method provides a human-readable description of the client object,
  # including its class name and the base URL it is configured to use.
  #
  # @return [ String ] a string representation in the format "#<Camel::Client@http://localhost:9292>"
  def inspect
    "#<#{self.class}@#{redact_uri(@base_url)}>"
  end

  alias to_s inspect

  private

  # Returns a copy of +uri+ with any userinfo password stripped, safe
  # for interpolation into exception messages.
  #
  # @param uri [ URI ] the URI to redact
  #
  # @return [ URI ] a copy with the password removed
  def redact_uri(uri)
    uri = uri.dup
    uri.password = nil
    uri
  end

  # Merges delta.tool_calls fragments into a per-stream accumulator,
  # so the yielded response carries the **complete-so-far**
  # tool-call set rather than a single-chunk fragment.
  #
  # Fragments are slotted by their explicit `index` field when present,
  # falling back to their position in the `tool_calls` array. Backends
  # such as llama.cpp stream each parallel call as its own single-element
  # chunk (position always 0), so when an unindexed fragment arrives
  # with a fresh `id` that differs from an occupied slot's, it starts a
  # new call at the next free slot instead of merging into it.
  #
  # On the final chunk (`response.done`), the accumulated `arguments`
  # string is `JSON.parse`d into a {JSON::GenericObject} so downstream
  # consumers can use method access (e.g. `args.user`).
  #
  # The done-chunk (empty delta, `finish_reason` present) carries no
  # fragments of its own; the accumulator still emits the assembled set.
  #
  # @param response [ Camel::Response ] the normalized stream chunk
  # @param acc [ Hash{Integer => Hash} ] per-index accumulator (mutated)
  # @return [ Camel::Response ] the response with accumulated tool_calls
  def accumulate_tool_calls(response, acc)
    return response unless response.message

    fragments = response.message.tool_calls

    if fragments
      fragments.each_with_index do |frag, i|
        key = frag.index if frag.index.is_a?(Integer)
        key ||= i
        if (entry = acc[key]) && frag.id && entry[:id] != frag.id
          key = i
          key += 1 while acc.key?(key)
          entry = nil
        end
        entry ||= acc[key] ||=
          { id: nil, type: nil,
            function: { name: nil, arguments: +'' } }
        entry[:id] = frag.id if frag.id
        entry[:type] = frag.type if frag.type
        if frag.function
          entry[:function][:name] =
            frag.function.name if frag.function.name
          entry[:function][:arguments] +=
            frag.function.arguments.to_s if frag.function.arguments
        end
      end
    elsif acc.empty?
      return response
    end

    if response.done
      acc.each_value do |entry|
        args = entry[:function][:arguments]
        next unless args.full?

        begin
          entry[:function][:arguments] =
            JSON.parse(args, object_class: JSON::GenericObject)
        rescue JSON::ParserError => e
          # The stream was cut short (e.g. the upstream engine was lost
          # mid tool-call), leaving a truncated arguments string. Keep the
          # raw value so callers can inspect it; raising here would be
          # misreported by excon as a socket error.
          warn "Ignoring unparseable tool-call arguments: #{e}"
        end
      end
    end

    response.message[:tool_calls] = JSON::GenericObject.from_hash(acc.values)
    response
  end

  # Pulls a single named parameter out of a URI's query string and returns
  # the cleaned URL alongside the extracted value.
  #
  # The named parameter is removed from the query; if it was the only param
  # the query is set to +nil+, otherwise the remainder is re-encoded.
  # When the same key appears more than once the *last* occurrence wins
  # (the query is scanned in reverse and the first match stops the search).
  #
  # By default the value is returned as the raw string (e.g.
  # +provider=openai+ → +"openai"+). Pass +disabled:+ to interpret the value
  # as a boolean toggle: it becomes +false+ exactly when the param equals the
  # +disabled:+ sentinel, +true+ otherwise (e.g. +ssl_verify_peer=false+ with
  # +disabled: 'false'+ → +false+).
  #
  # @param uri [ URI, String ] the URL to extract from (a string is parsed)
  # @param name [ String ] the query-parameter key to extract
  # @option :default [ Object ] the value returned when the query is absent
  #   or does not contain +name+ (default: +nil+)
  # @option :disabled [ String, nil ] when set, the value is coerced to a
  #   boolean: +false+ if it equals this string, +true+ otherwise
  # @return [ Array(URI, Object) ] the cleaned URL and the extracted value
  def extract_value_from_url(uri, name, default: nil, disabled: nil)
    url   = URI(uri)
    value = default
    url.query.present? or return url, value
    query_pairs = []
    found       = false
    URI.decode_www_form(url.query).reverse_each do |n, v|
      if name == n
        if found
          next
        else
          if disabled
            value = disabled != v
          else
            value = v
          end
          found = true
        end
      else
        query_pairs << [ n, v ]
      end
    end
    if query_pairs.any?
      url.query = URI.encode_www_form(query_pairs)
    else
      url.query = nil
    end
    return url, value
  end

  # The headers method constructs and returns a hash of HTTP headers.
  #
  # This method generates a set of standard HTTP headers required for making
  # requests to the Camel API, including the User-Agent and Content-Type. It
  # uses the instance's configured user agent or falls back to the class-level
  # user agent if none is set.
  #
  # @return [ Hash ] a hash containing the HTTP headers with keys 'User-Agent' and 'Content-Type'
  def headers
    {
      'User-Agent'   => @user_agent || self.class.user_agent,
      'Content-Type' => 'application/json; charset=utf-8',
    } | @api_key.full? { { 'Authorization' => "Bearer #@api_key" } }
  end

  # The user_agent method generates a formatted user agent string for API requests.
  #
  # This method creates a user agent identifier that combines the class name
  # with the library version, which is used to identify the client making
  # requests to the Camel API.
  #
  # @return [ String ] a formatted user agent string in the format "Camel::Client/1.2.3"
  def self.user_agent
    '%s/%s' % [ self, Camel::VERSION ]
  end

  # The excon method creates and returns a new Excon client instance configured
  # with the receiver's timeout and debugging settings.
  #
  # This method constructs an Excon client object using the provided URL and
  # configures it with connection, read, and write timeouts, SSL verification
  # settings, and debug mode based on the instance variables of the receiver.
  # It compacts the parameters hash to remove any nil values before passing
  # them to Excon.new.
  #
  # @param url [ String ] the URL to be used for the Excon client
  #
  # @return [ Excon ] a new Excon client instance configured with the specified parameters
  def excon(url)
    params = {
      connect_timeout: @connect_timeout,
      read_timeout:    @read_timeout,
      write_timeout:   @write_timeout,
      ssl_verify_peer: @ssl_verify_peer,
      debug:           @debug,
    }.compact
    Excon.new(url, params)
  end

  # The parse_json method attempts to parse a JSON string into a structured
  # object.
  #
  # This method takes a string containing JSON data and converts it into a Ruby
  # object using the JSON.parse method. It specifies Camel::Response as the
  # object class to ensure that the parsed data is wrapped in the appropriate
  # response structure.
  #
  # @param string [ String ] the JSON string to be parsed
  #
  # @return [ Camel::Response, nil ] the parsed JSON object or nil if parsing fails
  def parse_json(string)
    JSON.parse(string, object_class: Camel::Response)
  rescue JSON::ParserError => e
    warn "Caught #{e.class}: #{e}"
    return
  end

  # Parses a single SSE line, normalizes the chunk into Ollama response
  # shape, and returns a {Camel::Response}.
  #
  # Returns nil for blank lines (SSE event separators), comment
  # lines (any line starting with `:`, e.g. `: ping` keep-alives per
  # the SSE spec), and the `data: [DONE]` sentinel.
  #
  # @param line [ String ] a single line from the SSE stream
  #
  # @return [ Camel::Response, nil ]
  def parse_sse(line)
    return if line.blank?
    return if line.start_with?(':')
    return if line.start_with?('data: [DONE]')
    line = line.sub(/\Adata:\s*/, '')
    chunk = parse_json(line) and normalize_openai(chunk)
  end

  # Translates an OpenAI-shaped response into the Ollama response shape
  # that {Camel::Handlers} and downstream consumers expect.
  #
  # Passes through non-chat responses (tags, show, embeddings, etc.)
  # unchanged. For chat completions, maps `choices[0].message` or
  # `choices[0].delta` into `message`, sets `done`, and removes the
  # `choices` wrapper.
  #
  # @param response [ Camel::Response ] the parsed OpenAI response
  #
  # @return [ Camel::Response ] normalized or original
  def normalize_openai(response)
    return response unless response.choices.is_a?(Array) &&
      response.choices.any?
    choice = response.choices.first
    if choice.delta
      normalize_stream_chunk(response, choice)
    else
      normalize_completion(response, choice)
    end
  end

  # Normalizes a streaming OpenAI chunk (carrying a `delta`) into the
  # flat Ollama response shape used by consumers.
  #
  # `thinking` is populated from either `reasoning_content` (OpenAI) or
  # `reasoning` (llama.cpp / llama-swap / Ollama), whichever is present.
  # `done` is derived from the presence of `finish_reason`.
  #
  # @param chunk [ JSON::GenericObject ] the raw OpenAI chunk
  # @param choice [ JSON::GenericObject ] the first `choices` entry
  # @return [ Camel::Response ] the normalized response
  def normalize_stream_chunk(chunk, choice)
    delta = choice.delta
    message = {
      role:         delta.role || 'assistant',
      content:      delta.content,
      thinking:     delta.reasoning_content || delta.reasoning,
      tool_calls:   delta.tool_calls,
    }.compact
    result = chunk.to_hash
    result[:message] = message
    result[:done]    = !choice.finish_reason.nil?
    result.delete(:choices)
    Camel::Response.from_hash(result)
  end

  # Normalizes a non-streaming OpenAI completion (carrying a full
  # `message`) into the flat Ollama response shape used by consumers.
  #
  # `thinking` is populated from either `reasoning_content` (OpenAI) or
  # `reasoning` (llama.cpp / llama-swap / Ollama), whichever is present.
  # The result is always marked `done`.
  #
  # @param chunk [ JSON::GenericObject ] the raw OpenAI completion
  # @param choice [ JSON::GenericObject ] the first `choices` entry
  # @return [ Camel::Response ] the normalized response
  def normalize_completion(chunk, choice)
    msg     = choice.message
    message = {
      role:         msg.role || 'assistant',
      content:      msg.content,
      thinking:     msg.reasoning_content || msg.reasoning,
      tool_calls:   msg.tool_calls,
    }.compact
    result = chunk.to_hash
    result[:message] = message
    result[:done]    = true
    result.delete(:choices)
    Camel::Response.from_hash(result)
  end
end
