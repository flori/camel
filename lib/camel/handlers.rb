# A module that groups together various handler classes used to process
# responses from the Camel API.
#
# Handlers are responsible for defining how API responses should be processed, displayed, or stored.
# They implement a common interface that allows them to be passed as arguments to client commands,
# providing flexibility in how response data is handled.
#
# @example Using a handler with a client command
#   camel.generate(model: 'tiny', prompt: 'Hello World', &Print)
module Camel::Handlers
end

require 'camel/handlers/concern'
require 'camel/handlers/collector'
require 'camel/handlers/nop'
require 'camel/handlers/single'
require 'camel/handlers/markdown'
require 'camel/handlers/print'
require 'camel/handlers/dump_json'
require 'camel/handlers/dump_yaml'
require 'camel/handlers/say'
