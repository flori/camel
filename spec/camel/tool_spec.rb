describe Camel::Tool do
  let :location do
    Camel::Tool::Function::Parameters::Property.new(
      type: 'string',
      description: 'The location to get the weather for, e.g. Berlin, Berlin',
    )
  end

  let :format do
    Camel::Tool::Function::Parameters::Property.new(
      type: 'string',
      description: "The format to return the weather in, e.g. 'celsius' or 'fahrenheit'",
      enum: %w[ celsius fahrenheit ]
    )
  end

  let :parameters do
    Camel::Tool::Function::Parameters.new(
      type: 'object',
      properties: { location:, format: },
      required: %w[ location format ],
    )
  end

  let :function do
    Camel::Tool::Function.new(
      name: 'get_current_weather',
      description: 'Get the current weather for a location',
      parameters:,
    )
  end

  let :tool do
    described_class.new(
      type: 'function',
      function:,
    )
  end

  it 'can be instantiated' do
    expect(tool).to be_a described_class
  end

  it 'cannot be converted to JSON' do
    expect(tool.as_json).to eq(
      type: 'function',
      function: {
        name: 'get_current_weather',
        description: "Get the current weather for a location",
        parameters: {
          type: "object",
          properties: {
            location: {
              type: "string",
              description: "The location to get the weather for, e.g. Berlin, Berlin"
            },
            format: {
              type: "string",
              description: "The format to return the weather in, e.g. 'celsius' or 'fahrenheit'",
              enum: ["celsius", "fahrenheit"]
            }
          },
          required: ["location", "format"]
        },
      }
    )
    expect(tool.to_json).to eq(
      %{{"type":"function","function":{"name":"get_current_weather","description":"Get the current weather for a location","parameters":{"type":"object","properties":{"location":{"type":"string","description":"The location to get the weather for, e.g. Berlin, Berlin"},"format":{"type":"string","description":"The format to return the weather in, e.g. 'celsius' or 'fahrenheit'","enum":["celsius","fahrenheit"]}},"required":["location","format"]}}}}
    )
  end

  context 'with nested properties' do
    let :address do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'string',
        description: 'Street address',
      )
    end

    let :city do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'string',
        description: 'City name',
      )
    end

    let :location_details do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'object',
        description: 'Location details',
        properties: { address: address, city: city },
      )
    end

    let :nested_parameters do
      Camel::Tool::Function::Parameters.new(
        type: 'object',
        properties: { location: location_details },
        required: %w[ location ],
      )
    end

    let :nested_tool do
      described_class.new(
        type: 'function',
        function: Camel::Tool::Function.new(
          name: 'get_location',
          description: 'Get location info',
          parameters: nested_parameters,
        ),
      )
    end

    it 'can serialize nested properties' do
      expect(nested_tool.as_json[:function][:parameters][:properties][:location]).to eq({
        type: 'object',
        description: 'Location details',
        properties: {
          address: { type: 'string', description: 'Street address' },
          city: { type: 'string', description: 'City name' }
        }
      })
    end

    it 'can serialize deeply nested properties' do
      lat = Camel::Tool::Function::Parameters::Property.new(type: 'number', description: 'Latitude')
      lng = Camel::Tool::Function::Parameters::Property.new(type: 'number', description: 'Longitude')
      coords = Camel::Tool::Function::Parameters::Property.new(
        type: 'object',
        description: 'GPS coordinates',
        properties: { lat: lat, lng: lng }
      )
      loc = Camel::Tool::Function::Parameters::Property.new(
        type: 'object',
        description: 'Location',
        properties: { coordinates: coords }
      )
      event = Camel::Tool::Function::Parameters::Property.new(
        type: 'object',
        description: 'Event',
        properties: { location: loc }
      )

      deep_tool = described_class.new(
        type: 'function',
        function: Camel::Tool::Function.new(
          name: 'get_event',
          description: 'Get event info',
          parameters: Camel::Tool::Function::Parameters.new(
            type: 'object',
            properties: { details: event },
            required: %w[ details ]
          )
        )
      )

      expect(deep_tool.as_json[:function][:parameters][:properties][:details][:properties][:location][:properties][:coordinates][:properties][:lat][:type]).to eq('number')
    end
  end

  context 'with array properties' do
    let :tags do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'array',
        description: 'A list of tags',
        items: 'string'
      )
    end

    let :edit_item do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'object',
        description: 'An edit block',
        properties: {
          search: Camel::Tool::Function::Parameters::Property.new(type: 'string', description: 'Search text'),
          replace: Camel::Tool::Function::Parameters::Property.new(type: 'string', description: 'Replace text')
        }
      )
    end

    let :edits do
      Camel::Tool::Function::Parameters::Property.new(
        type: 'array',
        description: 'A list of edits',
        items: edit_item
      )
    end

    let :array_parameters do
      Camel::Tool::Function::Parameters.new(
        type: 'object',
        properties: { tags: tags, edits: edits },
        required: %w[ tags edits ]
      )
    end

    let :array_tool do
      described_class.new(
        type: 'function',
        function: Camel::Tool::Function.new(
          name: 'update_content',
          description: 'Update content with tags and edits',
          parameters: array_parameters
        )
      )
    end

    it 'can serialize simple array properties' do
      expect(array_tool.as_json[:function][:parameters][:properties][:tags]).to eq({
        type: 'array',
        description: 'A list of tags',
        items: 'string'
      })
    end

    it 'can serialize complex array properties (objects)' do
      expect(array_tool.as_json[:function][:parameters][:properties][:edits]).to eq({
        type: 'array',
        description: 'A list of edits',
        items: {
          type: 'object',
          description: 'An edit block',
          properties: {
            search: { type: 'string', description: 'Search text' },
            replace: { type: 'string', description: 'Replace text' }
          }
        }
      })
    end
  end
end
