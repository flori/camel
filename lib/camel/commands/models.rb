# A command class that represents the models API endpoint for Camel.
#
# This class is used to interact with the OpenAI-compatible models endpoint,
# which retrieves the list of models available on the inference server. It
# inherits from the base command structure and provides the functionality to
# execute model listing requests.
#
# @example Retrieving a list of available models
#   models = camel.models
#   models.data # => array of model information objects
class Camel::Commands::Models

  # The path method returns the API endpoint path for model listing requests.
  #
  # This class method provides the specific URL path used to interact with the
  # models endpoint. It is utilized internally by the command structure to
  # determine the correct API route for retrieving information about the
  # models available on the server.
  #
  # @return [ String ] the API endpoint path '/v1/models' for model listing
  #   requests
  def self.path
    '/v1/models'
  end

  # The initialize method sets up a new instance with streaming disabled.
  #
  # This method is responsible for initializing a new object instance and
  # configuring it with a default setting that disables streaming behavior. It
  # is typically called during the object creation process to establish the
  # initial state of the instance.
  #
  # @param parameters [ Hash ] a hash containing initialization parameters
  def initialize(**parameters)
    parameters.empty? or raise ArgumentError,
      "Invalid parameters: #{parameters.keys * ' '}"
    @stream = false
  end

  # The stream attribute reader returns the streaming behavior setting
  # associated with the object.
  #
  # @return [ TrueClass, FalseClass ] the streaming behavior flag, indicating
  #   whether streaming is enabled for the command execution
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
  # This method initiates a request to the models endpoint, utilizing the
  # client instance to send the request and process responses through the
  # provided handler. It handles non-streaming scenarios since model listings
  # do not support streaming.
  #
  # @param handler [ Camel::Handlers ] the handler object responsible for
  #   processing API responses
  #
  # @return [ self ] returns the current instance after initiating the request
  def perform(handler)
    @client.request(method: :get, path: self.class.path, stream:, handler:)
  end
end
