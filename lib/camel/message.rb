# Camel::Message
#
# Represents a message object used in communication with the Camel API.
# This class encapsulates the essential components of a message, including
# the role of the sender, the content of the message, optional thinking
# content, associated images, and tool calls.
#
# @example Creating a basic message
#   message = Camel::Message.new(
#     role: 'user',
#     content: 'Hello, world!'
#   )
#
# @example Creating a message with additional attributes
#   image = Camel::Image.for_filename('path/to/image.jpg')
#   message = Camel::Message.new(
#     role: 'user',
#     content: 'Look at this image',
#     images: [image]
#   )
class Camel::Message
  include Camel::DTO

  # The role attribute reader returns the role associated with the message.
  #
  # @return [ String ] the role of the message sender, such as 'user' or 'assistant'
  attr_reader :role

  # The content attribute reader returns the textual content of the message.
  #
  # @return [ String ] the content of the message
  attr_reader :content

  # The thinking attribute reader returns the thinking content associated with the message.
  #
  # @return [ String, nil ] the thinking content of the message, or nil if not set
  attr_reader :thinking

  # The images attribute reader returns the image objects associated with the message.
  #
  # @return [ Array<Camel::Image>, nil ] an array of image objects, or nil if no images are associated with the message
  attr_reader :images

  # The tool_calls attribute reader returns the tool call hashes or objects
  # associated with the message.
  #
  # @return [ Array<Hash>, nil ] an array of tool call definitions, or nil if none
  attr_reader :tool_calls

  # The tool_name attribute reader returns the name of the tool used in the
  # message, if any.
  #
  # @return [ String, nil ] the name of the tool, or nil if not set
  attr_reader :tool_name

  # The tool_call_id attribute reader returns the ID of the tool call that
  # this message is a response to.
  #
  # @return [ String, nil ] the tool call ID, or nil if not set
  attr_reader :tool_call_id

  # The initialize method sets up a new Message instance with the specified attributes.
  #
  # @param role [ String ] the role of the message sender, such as 'user' or 'assistant'
  # @param content [ String ] the textual content of the message
  # @param thinking [ String, nil ] optional thinking content for the message
  # @param images [ Camel::Image, Array<Camel::Image>, nil ] optional image objects associated with the message
  # @param tool_calls [ Hash, Array<Hash>, nil ] optional tool calls made in the message
  # @param tool_call_id [ String, nil ] the ID of the tool call this message responds to
  def initialize(role:, content:, thinking: nil, images: nil, tool_calls: nil, tool_name: nil, tool_call_id: nil, **)
    images and images = Array(images).map { Camel::Image.convert(_1) }
    @role, @content, @thinking, @images, @tool_calls, @tool_name, @tool_call_id =
      role, content, thinking, images, (Array(tool_calls) if tool_calls),
      tool_name, tool_call_id
  end
end
