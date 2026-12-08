require 'camel/json_loader'

# Sampling parameters for OpenAI-compatible chat completions.
#
# Only accepts the keys that appear in OpenAI's
# /v1/chat/completions request body. Engine-specific
# parameters (top_k, min_p, mirostat, num_gpu, etc.)
# belong in the llama.cpp executable flags or
# llama-swap YAML config, not in the request.
#
# @example Creating options
#   options = Camel::Options.new(temperature: 0.7, max_tokens: 128)
#
# @example Loading from a JSON file
#   options = Camel::Options.load_from_json('my_options.json')
class Camel::Options
  include Camel::DTO
  extend Camel::JSONLoader

  # A type-constraint marker for array-typed fields in {Options}.
  #
  # Created via `Data.define(:type)` so each instance carries a single
  # `type` member holding the expected element class. Used in the
  # class-level `@@types` table to declare "array of T" constraints
  # that the generated setter methods enforce at assignment time.
  #
  # @example Declaring a stop-sequences field
  #   @@types = {
  #     stop: TypedArray[String],
  #   }
  #
  # @example Validation in the generated setter
  #   when TypedArray
  #     value.is_a?(Array) and value.all? { _1.is_a?(type.type) }
  TypedArray = Data.define(:type)

  # Keys accepted by OpenAI's /v1/chat/completions endpoint
  @@types = {
    temperature:       Float,
    top_p:             Float,
    max_tokens:        Integer,
    frequency_penalty: Float,
    presence_penalty:  Float,
    stop:              TypedArray[String],
    seed:              Integer,
  }.freeze

  @@types.each do |name, type|
    attr_reader name

    define_method("#{name}=") do |value|
      instance_variable_set(
        "@#{name}",
        if value.nil?
          nil
        else
          case type
          when Class
            send(type.name, value)
          when TypedArray
            if value.is_a?(Array) and value.all? { _1.is_a?(type.type) }
              value
            else
              raise TypeError, "#{value} contains type other than #{type.type}"
            end
          when Array
            if type.include?(value)
              value
            else
              raise TypeError, "#{value} not in #{type * ?|}"
            end
          end
        end
      )
    end
  end

  class_eval %{
    def initialize(#{@@types.keys.map { "#{_1}: nil" }.join(', ') + ', **'})
      #{@@types.keys.map { "self.#{_1} = #{_1}" }.join(?\n)}
    end
  }

  # The [] method creates a new instance of the class using a hash of attributes.
  #
  # This class method provides a convenient way to instantiate an object by
  # passing a hash containing the desired attribute values. It converts the
  # hash keys to symbols and forwards them as keyword arguments to the
  # constructor.
  #
  # @param value [ Hash ] a hash containing the attribute names and their values
  #
  # @return [ self ] a new instance of the class initialized with the provided
  #   attributes
  def self.[](value)
    new(**value.to_h)
  end
end
