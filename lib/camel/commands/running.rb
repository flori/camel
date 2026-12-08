# A command class that represents the running models endpoint for Camel.
#
# This class is used to interact with llama-swap's /running endpoint, which
# retrieves information about currently loaded (running) models. It inherits
# from the base command structure and provides the necessary functionality to
# execute running-models requests for monitoring active model processes.
#
# @example Retrieving information about running models
#   running = camel.running
#   running.running # => array of running model information
class Camel::Commands::Running
  # The path method returns the API endpoint path for running-models requests.
  #
  # This class method provides the specific URL path used to interact with the
  # llama-swap running endpoint. It is utilized internally by the command
  # structure to determine the correct API route for retrieving information
  # about running models.
  #
  # @return [ String ] the API endpoint path '/running' for running-models
  #   requests
  def self.path
    '/running'
  end

  # The initialize method sets up a new instance with streaming disabled.
  #
  # This method is responsible for initializing a new object instance and
  # configuring it with a default setting that disables streaming behavior. It
  # is typically called during the object creation process to establish
  # the initial state of the instance.
  #
  # @param parameters [ Hash ] a hash containing initialization parameters
  #                           (must be empty for this command)
  #
  # @raise [ ArgumentError ] if any parameters are provided (the running
  #                           endpoint does not accept parameters)
  def initialize(**parameters)
    parameters.empty? or raise ArgumentError,
      "Invalid parameters: #{parameters.keys * ' '}"
    @stream = false
  end

  # The stream attribute reader returns the streaming behavior setting
  # associated with the object.
  #
  # @return [ TrueClass, FalseClass ] the streaming behavior flag, indicating
  #         whether streaming is enabled for the command execution
  #         (always false for running commands)
  attr_reader :stream

  # The client attribute writer allows setting the client instance associated
  # with the object.
  #
  # This method assigns the client that will be used to perform requests and
  # handle responses for this command. It is typically called internally when a
  # command is executed through a client instance.
  #
  # @attr_writer [ Camel::Client ] the assigned client instance
  attr_writer :client

  # The perform method executes a command request using the specified handler.
  #
  # This method initiates a GET request to llama-swap's /running endpoint,
  # utilizing the client instance to send the request and process responses
  # through the provided handler. It handles non-streaming scenarios since
  # running commands do not support streaming.
  #
  # @param handler [ Camel::Handler ] the handler object responsible for
  #   processing API responses
  #
  # @return [ self ] returns the current instance after initiating the request
  def perform(handler)
    @client.request(method: :get, path: self.class.path, stream:, handler:)
  rescue Camel::Errors::EndpointNotFoundError => e
    response = Camel::Response[
      error_class: e.class,
      error:       e.message,
      running:     [],
    ]
    handler.(response)
  end
end
