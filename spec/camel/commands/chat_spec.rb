describe Camel::Commands::Chat do
  let :messages do
    [ Camel::Message.new(
      role: 'user', content: "Let's play Global Thermonuclear War."
    ) ]
  end

  it 'can be instantiated' do
    chat = described_class.new(model: 'tiny', messages:, stream: true)
    expect(chat).to be_a described_class
  end

  it 'can handle a single hash as messages' do
    message = { role: 'user', content: 'hi' }
    chat = described_class.new(model: 'tiny', messages: message)
    expect(chat.messages).to eq [
      { role: 'user', content: [{ type: 'text', text: 'hi' }] }
    ]
  end

  it 'can handle arrays of hashes as messages' do
    chat = described_class.new(
      model: 'tiny',
      messages: [ { role: 'user', content: 'hi' } ]
    )
    expect(chat.messages).to eq [
      { role: 'user', content: [{ type: 'text', text: 'hi' }] }
    ]
  end

  it 'serializes to the OpenAI chat-completions body' do
    chat = described_class.new(model: 'tiny', messages:, stream: true)
    expect(chat.to_json).to eq(
      '{"model":"tiny","messages":[{"role":"user",' \
      '"content":[{"type":"text","text":"Let\'s play Global Thermonuclear War."}]}],"stream":true}'
    )
  end

  it 'passes OpenAI sampling parameters through' do
    chat = described_class.new(
      model: 'tiny', messages:,
      options: Camel::Options.new(
        temperature: 0.7, max_tokens: 128, top_p: 0.9
      )
    )
    json = JSON.parse(chat.to_json)
    expect(json).to include(
      'temperature' => 0.7, 'max_tokens' => 128, 'top_p' => 0.9
    )
    expect(json).not_to include('options', 'think')
  end

  it 'maps think: "high" into chat_template_kwargs' do
    chat = described_class.new(
      model: 'tiny', messages:, think: 'high'
    )
    json = JSON.parse(chat.to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => true, 'reasoning_effort' => 'high'
    )
    expect(json).not_to include('think')
  end

  it 'maps think: true into chat_template_kwargs' do
    json = JSON.parse(described_class.new(
      model: 'tiny', messages:, think: true
    ).to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => true
    )
  end

  it 'maps think: false into chat_template_kwargs' do
    json = JSON.parse(described_class.new(
      model: 'tiny', messages:, think: false
    ).to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => false
    )
  end

  it 'maps think: "enabled" to true' do
    json = JSON.parse(described_class.new(
      model: 'tiny', messages:, think: 'enabled'
    ).to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => true
    )
  end

  it 'maps think: "disabled" to false' do
    json = JSON.parse(described_class.new(
      model: 'tiny', messages:, think: 'disabled'
    ).to_json)
    expect(json['chat_template_kwargs']).to eq(
      'enable_thinking' => false
    )
  end

  it 'omits chat_template_kwargs when think is nil' do
    json = JSON.parse(described_class.new(
      model: 'tiny', messages:
    ).to_json)
    expect(json).not_to include('chat_template_kwargs', 'think')
  end

  describe 'openai provider dialect' do
    let(:openai_client) { double('Camel::Client', provider: 'openai') }

    it 'maps think: "high" to top-level reasoning_effort' do
      chat = described_class.new(model: 'tiny', messages:, think: 'high')
      chat.client = openai_client
      json = JSON.parse(chat.to_json)
      expect(json['reasoning_effort']).to eq 'high'
      expect(json).not_to include('chat_template_kwargs', 'think')
    end

    it 'omits reasoning_effort when think is false' do
      chat = described_class.new(model: 'tiny', messages:, think: false)
      chat.client = openai_client
      json = JSON.parse(chat.to_json)
      expect(json).not_to include('reasoning_effort', 'chat_template_kwargs', 'think')
    end

    it 'maps think: true to reasoning_effort "high"' do
      chat = described_class.new(model: 'tiny', messages:, think: true)
      chat.client = openai_client
      json = JSON.parse(chat.to_json)
      expect(json['reasoning_effort']).to eq 'high'
    end

    it 'maps think: "enabled" to reasoning_effort "high"' do
      chat = described_class.new(model: 'tiny', messages:, think: 'enabled')
      chat.client = openai_client
      json = JSON.parse(chat.to_json)
      expect(json['reasoning_effort']).to eq 'high'
    end

    it 'omits reasoning_effort when think is "disabled"' do
      chat = described_class.new(model: 'tiny', messages:, think: 'disabled')
      chat.client = openai_client
      json = JSON.parse(chat.to_json)
      expect(json).not_to include('reasoning_effort', 'chat_template_kwargs', 'think')
    end
  end

  it 'can perform' do
    chat = described_class.new(model: 'tiny', messages:, stream: true)
    chat.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).with(
      method: :post, path: '/v1/chat/completions',
      handler: Camel::Handlers::NOP, stream: true,
      body: chat.to_json
    )
    chat.perform(Camel::Handlers::NOP)
  end
end
