describe Camel::MessageEncoder do
  let :image do
    Camel::Image.for_filename(asset('kitten.jpg'))
  end

  describe '#perform' do
    it 'encodes a text-only message with a single text part' do
      message = Camel::Message.new(role: 'user', content: 'hello')
      result = described_class.new(message).perform
      expect(result).to eq([
        {
          role: 'user',
          content: [ { type: 'text', text: 'hello' } ],
        }
      ])
    end

    it 'encodes multiple messages' do
      messages = [
        Camel::Message.new(role: 'system', content: 'be brief'),
        Camel::Message.new(role: 'user',   content: 'hi'),
      ]
      result = described_class.new(messages).perform
      expect(result.size).to eq 2
      expect(result[0][:role]).to eq 'system'
      expect(result[1][:content]).to eq(
        [ { type: 'text', text: 'hi' } ]
      )
    end

    it 'appends image_url parts after the text part' do
      message = Camel::Message.new(
        role: 'user', content: 'see this', images: image
      )
      result = described_class.new(message).perform
      content = result[0][:content]
      expect(content.size).to eq 2
      expect(content[0]).to eq(
        { type: 'text', text: 'see this' }
      )
      expect(content[1][:type]).to eq 'image_url'
      expect(content[1][:image_url][:url]).to eq image.data_url
    end

    it 'handles multiple images' do
      image2 = Camel::Image.for_base64('aGVsbG8=')
      message = Camel::Message.new(
        role: 'user', content: 'look', images: [ image, image2 ]
      )
      result = described_class.new(message).perform
      expect(result[0][:content].size).to eq 3
      expect(result[0][:content][1][:image_url][:url]).to eq image.data_url
      expect(result[0][:content][2][:image_url][:url]).to eq image2.data_url
    end

    it 'includes tool_calls when non-empty' do
      message = Camel::Message.new(
        role: 'assistant', content: '',
        tool_calls: [ { id: '1', function: { name: 'get_weather' } } ]
      )
      result = described_class.new(message).perform
      expect(result[0][:tool_calls]).to eq(
        [ { id: '1', type: 'function', function: { name: 'get_weather' } } ]
      )
    end

    it 'preserves an existing type key in tool_calls' do
      message = Camel::Message.new(
        role: 'assistant', content: '',
        tool_calls: [ { id: '1', type: 'function',
                        function: { name: 'get_weather' } } ]
      )
      result = described_class.new(message).perform
      expect(result[0][:tool_calls]).to eq(
        [ { id: '1', type: 'function',
            function: { name: 'get_weather' } } ]
      )
    end

    it 'omits tool_calls when nil' do
      message = Camel::Message.new(role: 'user', content: 'hi')
      result = described_class.new(message).perform
      expect(result[0]).not_to have_key(:tool_calls)
    end

    it 'omits tool_calls when empty array' do
      message = Camel::Message.new(
        role: 'assistant', content: 'hi', tool_calls: []
      )
      result = described_class.new(message).perform
      expect(result[0]).not_to have_key(:tool_calls)
    end

    it 'emits tool_call_id and name for tool-role messages' do
      message = Camel::Message.new(
        role: 'tool', content: '22\u00b0C sunny',
        tool_name: 'get_weather', tool_call_id: 'call_xyz789'
      )
      result = described_class.new(message).perform
      expect(result[0][:tool_call_id]).to eq 'call_xyz789'
      expect(result[0][:name]).to eq 'get_weather'
    end

    it 'omits tool_call_id and name for non-tool messages' do
      message = Camel::Message.new(
        role: 'user', content: 'hi',
        tool_name: 'ignored', tool_call_id: 'should_not_appear'
      )
      result = described_class.new(message).perform
      expect(result[0]).not_to have_key(:tool_call_id)
      expect(result[0]).not_to have_key(:name)
    end

    it 'drops storage-only fields (thinking, tool_name)' do
      message = Camel::Message.new(
        role: 'assistant', content: 'hi',
        thinking: 'deep thought', tool_name: 'search'
      )
      result = described_class.new(message).perform
      expect(result[0]).not_to have_key(:thinking)
      expect(result[0]).not_to have_key(:tool_name)
      expect(result[0].keys).to contain_exactly(:role, :content)
    end
  end

  describe '.new' do
    it 'accepts a scalar Message and wraps it' do
      message = Camel::Message.new(role: 'user', content: 'hi')
      result = described_class.new(message).perform
      expect(result.size).to eq 1
    end

    it 'accepts an Array of Messages' do
      messages = [
        Camel::Message.new(role: 'user', content: 'a'),
        Camel::Message.new(role: 'user', content: 'b'),
      ]
      result = described_class.new(messages).perform
      expect(result.size).to eq 2
    end
  end
end
