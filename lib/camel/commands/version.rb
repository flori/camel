
# A command class that represents the version API endpoint for Camel.
#
# This class is used to interact with the Camel API's version endpoint,
# which retrieves information about the Camel server's version. It inherits
# from the base command structure and provides the necessary functionality
# to execute version requests.
#
# @example Retrieving the Camel server version
#   version = camel.version
#   puts version[:version] # => "0.1.0" or similar version string
class Camel::Commands::Version
  # The path method returns the API endpoint path for version requests.
  #
  # This class method provides the specific URL path used to interact with the
  # Camel API's version endpoint. It is utilized internally by the command
  # structure to determine the correct API route for version-related
  # operations.
  #
  # @return [ String ] the API endpoint path '/api/version' for version
  #   requests
  def self.path
    '/api/version'
  end

  # The initialize method sets up a new instance with streaming disabled.
  #
  # This method is responsible for initializing a new object instance and
  # configuring it with a default setting that disables streaming behavior.
  # It is typically called during the object creation process to establish
  # the initial state of the instance.
  def initialize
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
  # This method initiates a request to the Camel API endpoint associated with
  # the command, utilizing the client instance to send the request and process
  # responses through the provided handler. It handles both streaming and
  # non-streaming scenarios based on the command's configuration.
  #
  # @param handler [ Camel::Handler ] the handler object responsible for processing API responses
  #
  # @return [ self ] returns the current instance after initiating the request
  def perform(handler)
    @client.request(method: :get, path: self.class.path, stream:, handler:)
  rescue Camel::Errors::EndpointNotFoundError => e
    response = Camel::Response[
      error_class: e.class,
      error:       e.message,
      version:     '0.0.0',
    ]
    handler.(response)
  end
end
