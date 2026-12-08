# A command class that represents the show (props) API endpoint for Camel.
#
# This class retrieves detailed runtime properties for a specific model from a
# llama.cpp upstream via the /props endpoint, including the chat template,
# generation defaults, and chat_template_caps (which advertises supported
# reasoning-effort levels and tool-calling capabilities).
#
# @example Retrieving detailed properties about a model
#   props = camel.show(model: 'qwen4-35b')
#   props.chat_template_caps.supports_reasoning_effort
class Camel::Commands::Show
  # The path method returns the API endpoint path for show requests.
  #
  # The model id is appended as a query string, so a request for model
  # 'tiny' resolves to `/props?model=tiny`.
  #
  # @param model [ String ] the id of the model to fetch properties for
  #
  # @return [ String ] the API endpoint path for show requests
  def self.path(model)
    format('/props?model=%s', model)
  end

  # The initialize method sets up a new instance with streaming disabled.
  #
  # @param model [ String ] the name of the model to fetch properties for
  def initialize(model:)
    @model = model
    @stream = false
  end

  # The model attribute reader returns the model name associated with the
  # object.
  #
  # @return [ String ] the model whose properties are being requested
  attr_reader :model

  # The stream attribute reader returns the streaming behavior setting
  # associated with the object.
  #
  # @return [ TrueClass, FalseClass ] the streaming behavior flag (always
  #         false for show commands)
  attr_reader :stream

  # The client attribute writer allows setting the client instance associated
  # with the object.
  #
  # @attr_writer [ Camel::Client ] the assigned client instance
  attr_writer :client

  # The perform method executes a command request using the specified handler.
  #
  # This method initiates a GET request to `/props?model=:model`, utilizing
  # the client instance to send the request and process responses through the
  # provided handler.
  #
  # @param handler [ Camel::Handler ] the handler object responsible for
  #   processing API responses
  #
  # @return [ self ] returns the current instance after initiating the request
  def perform(handler)
    @client.request(
      method: :get, path: self.class.path(@model), stream:, handler:
    )
  rescue Camel::Errors::EndpointNotFoundError => e
    response = Camel::Response[
      error_class: e.class,
      error:       e.message,
    ]
    handler.(response)
  end
end
