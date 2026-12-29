describe Camel::Message do
  let :image do
    Camel::Image.for_filename(asset('kitten.jpg'))
  end

  let :tool_call do
    { name: "search", arguments: { query: "ruby" } }
  end

  let :message do
    described_class.new(
      role:    'user',
      content: 'hello world',
      thinking: 'which world?',
      tool_calls: [ tool_call ],
      tool_name: 'search'
    )
  end

  it 'can be instantiated' do
    expect(message).to be_a described_class
  end

  context 'without images' do
    it 'can be converted to JSON' do
      expect(message.as_json).to eq(
        role: 'user',
        content: 'hello world',
        thinking: 'which world?',
        tool_calls: [ tool_call ],
        tool_name: 'search'
      )
      expect(message.to_json).to eq(
        '{"role":"user","content":"hello world","thinking":"which world?","tool_calls":[{"name":"search","arguments":{"query":"ruby"}}],"tool_name":"search"}'
      )
    end

    it 'can be restored from JSON' do
      expect(described_class.from_hash(JSON(<<~'end'))).to be_a described_class
      {"role":"user","content":"hello world","thinking":"which world?","tool_calls":[{"name":"search","arguments":{"query":"ruby"}}],"tool_name":"search"}
      end
    end

    it 'can be eq(ual) to itself' do
      expect(message).to eq message
    end

    it 'can be eq(ual) to other message' do
      expect(message).to eq message.dup
      expect(message).not_to equal message.dup
    end
  end

  context 'with tool_call_id' do
    let :message do
      described_class.new(
        role:         'tool',
        content:      'result here',
        tool_name:    'search',
        tool_call_id: 'call_abc123'
      )
    end

    it 'stores tool_call_id' do
      expect(message.tool_call_id).to eq 'call_abc123'
    end

    it 'includes tool_call_id in as_json' do
      expect(message.as_json).to eq(
        role:         'tool',
        content:      'result here',
        tool_name:    'search',
        tool_call_id: 'call_abc123'
      )
    end

    it 'round-trips through JSON' do
      restored = described_class.from_hash(JSON(message.to_json))
      expect(restored.tool_call_id).to eq 'call_abc123'
    end
  end

  context 'with images' do
    let :message do
      described_class.new(
        role:    'user',
        content: 'hello world',
        thinking: 'which world?',
        images:  image,
        tool_calls: [ tool_call ],
        tool_name: 'search'
      )
    end

    it 'serializes images as storage hashes' do
      result = message.as_json
      expect(result[:images]).to be_a(Array)
      expect(result[:images].size).to eq 1
      expect(result[:images][0]).to eq(
        data: image.data, path: asset('kitten.jpg')
      )
    end

    it 'round-trips storage format through JSON' do
      json = message.to_json
      restored = described_class.from_hash(JSON(json))
      expect(restored).to be_a described_class
      expect(restored.images.size).to eq 1
      expect(Camel::Image.convert(restored.images[0])).to be_a(Camel::Image)
      expect(restored.images[0].as_json[:data]).to eq image.data
      expect(restored.images[0].as_json[:path]).to eq asset('kitten.jpg')
    end

    it 'restores legacy base64-string images via convert' do
      json = '{"role":"user","content":"hi","images":["%s"],"thinking":null}' %
        image.data
      restored = described_class.from_hash(JSON(json))
      expect(restored.images.size).to eq 1
      converted = Camel::Image.convert(restored.images[0])
      expect(converted).to be_a(Camel::Image)
      expect(converted.data).to eq image.data
    end

    it 'can be eq(ual) to itself' do
      expect(message).to eq message
    end

    it 'can be eq(ual) to other message' do
      expect(message).to eq message.dup
      expect(message).not_to equal message.dup
    end
  end
end
