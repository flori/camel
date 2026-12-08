describe Camel::Response do
  it 'is a subclass of JSON::GenericObject' do
    expect(described_class.ancestors).to include(JSON::GenericObject)
  end

  it 'can be instantiated with a hash' do
    response = described_class.new(model: 'tiny', status: 'success')
    expect(response.model).to eq 'tiny'
    expect(response.status).to eq 'success'
  end

  it 'parses JSON into a Response' do
    json = '{"model":"tiny","status":"success"}'
    response = JSON.parse(json, object_class: described_class)
    expect(response).to be_a(described_class)
    expect(response.model).to eq 'tiny'
    expect(response.status).to eq 'success'
  end

  describe '#as_json' do
    it 'returns a Hash' do
      response = described_class.new(model: 'tiny', status: 'success')
      expect(response.as_json).to be_a(Hash)
    end

    it 'matches to_hash' do
      response = described_class.new(model: 'tiny', status: 'success')
      expect(response.as_json).to eq(response.to_hash)
    end

    it 'includes all attributes' do
      response = described_class.new(
        model: 'tiny', status: 'success', size: 1024
      )
      expect(response.as_json).to include(
        model: 'tiny', status: 'success', size: 1024
      )
    end

    it 'round-trips through JSON' do
      original = described_class.new(model: 'tiny', status: 'success')
      json = JSON.generate(original.as_json)
      restored = JSON.parse(json, object_class: described_class)
      expect(restored.model).to eq original.model
      expect(restored.status).to eq original.status
    end
  end

  describe '.from_hash' do
    it 'creates a Response with dot-access on nested keys' do
      response = described_class.from_hash(
        model: 'tiny',
        message: { role: 'assistant', content: 'hi' },
        done: true
      )
      expect(response).to be_a(described_class)
      expect(response.model).to eq 'tiny'
      expect(response.message.role).to eq 'assistant'
      expect(response.message.content).to eq 'hi'
      expect(response.done).to be true
    end
  end

  describe '#response' do
    it 'returns message.content when message is present for Generate' do
      response = described_class.from_hash(
        message: { role: 'assistant', content: 'hi' }
      )
      expect(response.response).to eq 'hi'
    end

    it 'returns nil when message is absent' do
      response = described_class.new(model: 'tiny', status: 'success')
      expect(response.response).to be_nil
    end

    it 'returns nil for a message without content' do
      response = described_class.from_hash(
        message: { role: 'assistant' }, done: false
      )
      expect(response.response).to be_nil
    end
  end
end
