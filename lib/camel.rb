require 'json'
require 'uri'
require 'excon'
require 'tins'
require 'tins/xt/full'
require 'tins/xt/hash_union'
require 'tins/xt/string_camelize'

# The main module for the Camel Ruby client library.
#
# A client for OpenAI-compatible LLM inference engines (llama.cpp,
# vLLM, LM Studio, remote OpenAI, etc.). Speaks the OpenAI wire
# protocol and normalizes responses into a consistent shape.
#
# @example Accessing core components
#   Camel::Client
#   Camel::Handlers
#   Camel::Commands
#   Camel::DTO
module Camel
end

require 'camel/handlers'
require 'camel/base_url'
module Camel
  include Camel::Handlers
  extend Camel::BaseURL
end

require 'camel/version'
require 'camel/errors'
require 'camel/dto'
require 'camel/image'
require 'camel/message'
require 'camel/message_encoder'
require 'camel/tool'
require 'camel/tool/function'
require 'camel/tool/function/parameters'
require 'camel/tool/function/parameters/property'
require 'camel/response'
require 'camel/options'
require 'camel/body_mapper'

# A module that groups together various command classes used to
# interact with OpenAI-compatible inference engines.
#
# @example Accessing command classes
#   Camel::Commands::Chat
#   Camel::Commands::Generate
class Camel::Commands
end
require 'camel/commands/generate'
require 'camel/commands/chat'
require 'camel/commands/models'
require 'camel/commands/show'
require 'camel/commands/embeddings'
require 'camel/commands/running'
require 'camel/commands/version'

require 'camel/client'
