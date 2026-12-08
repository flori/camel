require 'term/ansicolor'

# A class that generates documentation links for Camel API commands.
#
# This class is responsible for creating human-readable documentation
# references for various Camel API endpoints. It maps command names to their
# corresponding documentation URLs, providing easy access to API documentation
# for developers working with the Camel client.
#
# @example Generating a documentation link for a command
#   doc = Camel::Client::Doc.new(:generate)
#   puts doc.to_s # => hyperlink to generate command documentation
class Camel::Client::Doc
  include Term::ANSIColor

  def initialize(name)
    @name = name
    @url  = Hash.new('https://github.com/flori/camel/blob/master/README.md').merge(
      generate:         'https://developers.openai.com/api/reference/resources/chat/subresources/completions/methods/create',
      chat:             'https://developers.openai.com/api/reference/resources/chat/subresources/completions/methods/create',
      models:           'https://developers.openai.com/api/reference/resources/models/methods/list',
      show:             'https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md#get-props-get-server-global-properties',
      embeddings:       'https://developers.openai.com/api/reference/resources/embeddings/methods/create',
      running:          'https://github.com/mostlygeek/llama-swap/issues/61',
      version:          'https://github.com/mostlygeek/llama-swap/blob/main/internal/server/apigroup.go#:~:text=func%20(s%20*Server)%20handleAPIVersion(',
    )[name]
  end

  # The to_s method converts the documentation object to a string representation.
  #
  # This method generates a human-readable string that includes a hyperlink to the
  # corresponding Camel API documentation for the command, if a URL is available.
  # The resulting string can be used for display purposes or logging.
  #
  # @return [ String ] a string representation containing the formatted documentation link
  #                     or an empty string if no URL is defined for the command
  def to_s
    (hyperlink(@url) { @name } if @url).to_s
  end
end
