describe Camel::Commands::Generate do
  it 'can be instantiated' do
    generate = described_class.new(model: 'tiny', prompt: 'Hello World')
    expect(generate).to be_a described_class
  end

  it 'builds a single user message from prompt' do
    generate = described_class.new(model: 'tiny', prompt: 'Hello World')
    expect(generate.to_json).to eq(
      '{"model":"tiny","messages":[{"role":"user",' \
      '"content":[{"type":"text","text":"Hello World"}]}]}'
    )
  end

  it 'builds system and user messages when system is given' do
    generate = described_class.new(
      model: 'tiny', prompt: 'Hello World', system: 'Be brief.'
    )
    expect(generate.to_json).to eq(
      '{"model":"tiny","messages":[' \
      '{"role":"system","content":[{"type":"text","text":"Be brief."}]},' \
      '{"role":"user","content":[{"type":"text","text":"Hello World"}]}]}'
    )
  end

  it 'includes stream in the body' do
    generate = described_class.new(
      model: 'tiny', prompt: 'Hello World', stream: true
    )
    expect(generate.to_json).to eq(
      '{"model":"tiny","messages":[{"role":"user",' \
      '"content":[{"type":"text","text":"Hello World"}]}],"stream":true}'
    )
  end

  it 'passes OpenAI sampling parameters through' do
    generate = described_class.new(
      model: 'tiny', prompt: 'hi',
      options: Camel::Options.new(
        temperature: 0.7, max_tokens: 128, stop: [ 'STOP' ], seed: 42
      )
    )
    json = JSON.parse(generate.to_json)
    expect(json).to include(
      'temperature' => 0.7, 'max_tokens' => 128,
      'stop' => [ 'STOP' ], 'seed' => 42
    )
    expect(json).not_to include('prompt', 'system', 'options')
  end

  it 'maps think: "high" into chat_template_kwargs' do
    json = JSON.parse(described_class.new(
      model: 'tiny', prompt: 'hi', think: 'high'
    ).to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => true, 'reasoning_effort' => 'high'
    )
    expect(json).not_to include('think')
  end

  describe 'openai provider dialect' do


    it 'maps think: "high" to top-level reasoning_effort' do
      json = JSON.parse(described_class.new(
        model: 'tiny', prompt: 'hi', think: 'high'
      ).then { |c| c.client = double('Camel::Client', provider: 'openai'); c }.to_json)
      expect(json['reasoning_effort']).to eq 'high'
      expect(json).not_to include('chat_template_kwargs', 'think')
    end

    it 'maps think: true to reasoning_effort "high"' do
      json = JSON.parse(described_class.new(
        model: 'tiny', prompt: 'hi', think: true
      ).then { |c| c.client = double('Camel::Client', provider: 'openai'); c }.to_json)
      expect(json['reasoning_effort']).to eq 'high'
      expect(json).not_to include('chat_template_kwargs', 'think')
    end

    it 'omits reasoning_effort when think is false' do
      json = JSON.parse(described_class.new(
        model: 'tiny', prompt: 'hi', think: false
      ).then { |c| c.client = double('Camel::Client', provider: 'openai'); c }.to_json)
      expect(json).not_to include('reasoning_effort')
      expect(json).not_to include('chat_template_kwargs', 'think')
    end

    it 'normalizes think: "enabled" to reasoning_effort "high"' do
      json = JSON.parse(described_class.new(
        model: 'tiny', prompt: 'hi', think: 'enabled'
      ).then { |c| c.client = double('Camel::Client', provider: 'openai'); c }.to_json)
      expect(json['reasoning_effort']).to eq 'high'
      expect(json).not_to include('chat_template_kwargs', 'think')
    end

    it 'normalizes think: "disabled" and omits reasoning_effort' do
      json = JSON.parse(described_class.new(
        model: 'tiny', prompt: 'hi', think: 'disabled'
      ).then { |c| c.client = double('Camel::Client', provider: 'openai'); c }.to_json)
      expect(json).not_to include('reasoning_effort', 'chat_template_kwargs', 'think')
    end
  end

  it 'can perform' do
    generate = described_class.new(
      model: 'tiny', prompt: 'Hello World', stream: true
    )
    generate.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).with(
      method: :post, path: '/v1/chat/completions',
      handler: Camel::Handlers::NOP, stream: true,
      body: generate.to_json
    )
    generate.perform(Camel::Handlers::NOP)
  end
end
