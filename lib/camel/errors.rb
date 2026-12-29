module Camel

  # A module that groups together various error classes used by the Camel client.
  #
  # This module serves as a namespace for custom exception types that are raised
  # when errors occur during interactions with the Camel API, providing more
  # specific information about the nature of the problem.
  module Errors
    # The base error class for Camel-related exceptions.
    #
    # This class serves as the parent class for all custom exceptions raised by the Camel library.
    # It provides a common foundation for error handling within the gem, allowing developers to
    # rescue specific Camel errors or the general error type when interacting with the Camel API.
    class Error < StandardError
    end

    # Camel error class for handling cases where a requested resource is not
    # found.
    #
    # This exception is raised when the requested model or resource could not
    # be located. Depending on the engine this surfaces as a 404 status code
    # (e. g. llama-swap) or as a 400 status code carrying an
    # invalid_request_error (e. g. the llama.cpp router).
    #
    # @example Handling a not found error
    #   begin
    #     camel.show(model: 'nonexistent-model')
    #   rescue Camel::Errors::NotFoundError
    #     puts "Model was not found"
    #   end
    class NotFoundError < Error
    end

    # A Camel error class for handling cases where a requested API endpoint is
    # not available on the server.
    #
    # This exception is raised when the server returns a 404 status code but the
    # error does not specifically indicate that a model or resource was not found
    # (as handled by {Camel::Errors::NotFoundError}). It typically occurs when an
    # endpoint is not supported by the specific inference engine or is disabled.
    #
    # @example Handling an endpoint not found error
    #   begin
    #     camel.show(model: 'tiny')
    #   rescue Camel::Errors::EndpointNotFoundError
    #     puts "This engine does not support /props"
    #   end
    class EndpointNotFoundError < Error
    end

    # Camel error class for handling cases where a requested resource is not
    # found.
    #
    # This exception is raised when the Camel API returns a 400 status code,
    # indicating that the request was bad, e. g. think mode was requested from
    # a non-thinking model. A 400 that carries an invalid_request_error naming
    # a missing model is escalated to {Camel::Errors::NotFoundError} instead.
    #
    # @example Handling a bad request error
    #   begin
    #     camel.generate(model: 'tiny', prompt: 'Hello World', think: true)
    #   rescue Camel::Errors::BadRequestError
    #     puts "Thinking not supported"
    #   end
    class BadRequestError < Error
    end

    # Raised when the server rejects a request because the rendered
    # prompt exceeds the model's available context window.
    #
    # @example Handling a context overflow error
    #   begin
    #     camel.chat(model: 'tiny', messages: long_history)
    #   rescue Camel::Errors::ContextSizeExceededError => e
    #     puts "Prompt too long (#{e.n_prompt_tokens} > #{e.n_ctx})"
    #   end
    class ContextSizeExceededError < BadRequestError
      # @!attribute [r] n_ctx
      #   The model's context window size in tokens, as reported by
      #   the engine in the error body. `nil` when the engine
      #   omits this field.
      #
      #   @return [Integer, nil]
      attr_reader :n_ctx

      # @!attribute [r] n_prompt_tokens
      #   The token count of the prompt that triggered the overflow,
      #   as reported by the engine in the error body. `nil` when
      #   the engine omits this field.
      #
      #   @return [Integer, nil]
      attr_reader :n_prompt_tokens

      # @param message [String] the error message
      # @param n_ctx [Integer, nil] the engine's context window size
      # @param n_prompt_tokens [Integer, nil] the prompt's token count
      def initialize(message = nil, n_ctx: nil, n_prompt_tokens: nil)
        @n_ctx           = n_ctx
        @n_prompt_tokens = n_prompt_tokens
        super(message)
      end
    end

    # Camel error class for handling timeout errors when communicating with
    # the Camel API.
    #
    # This exception is raised when a request to the Camel API times out
    # during connection, reading, or writing operations. It inherits from
    # Camel::Errors::Error and provides specific handling for timeout-related
    # issues.
    #
    # @example Handling a timeout error
    #   begin
    #     camel.generate(model: 'tiny', prompt: 'Hello World')
    #   rescue Camel::Errors::TimeoutError
    #     puts "Request timed out, consider increasing timeouts"
    #   end
    class TimeoutError < Error
    end

    # Camel error class for handling socket errors when communicating with the Camel API.
    #
    # This exception is raised when a socket-level error occurs while
    # attempting to connect to or communicate with the Camel API.
    # It inherits from Camel::Errors::Error and provides specific handling for
    # network-related issues that prevent successful API communication.
    #
    # @example Handling a socket error
    #   begin
    #     camel.generate(model: 'tiny', prompt: 'Hello World')
    #   rescue Camel::Errors::SocketError
    #     puts "Network connection failed"
    #   end
    class SocketError < Error
    end
  end
end
