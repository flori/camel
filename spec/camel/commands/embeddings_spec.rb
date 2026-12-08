describe Camel::Commands::Embeddings do
  it 'can be instantiated' do
    embeddings = described_class.new(
      model: 'qwen3-embedding',
      input:  'The sky is blue because of rayleigh scattering'
    )
    expect(embeddings).to be_a described_class
  end

  it 'serializes input to the OpenAI request shape' do
    embeddings = described_class.new(
      model: 'qwen3-embedding',
      input:  'The sky is blue because of rayleigh scattering'
    )
    expect(embeddings.to_json).to eq(
      '{"model":"qwen3-embedding","input":"The sky is blue ' \
      'because of rayleigh scattering","stream":false}'
    )
  end

  it 'accepts a batch of inputs' do
    embeddings = described_class.new(model: 'qwen3-embedding', input: %w[a b c])
    expect(embeddings.to_json).to eq(
      '{"model":"qwen3-embedding","input":["a","b","c"],"stream":false}'
    )
  end

  it 'can be performed' do
    embeddings = described_class.new(
      model: 'qwen3-embedding',
      input:  'The sky is blue'
    )
    embeddings.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).with(
      method: :post, path: '/v1/embeddings', handler: Camel::Handlers::NOP,
      stream: false,
      body: '{"model":"qwen3-embedding","input":"The sky is blue","stream":false}'
    )
    embeddings.perform(Camel::Handlers::NOP)
  end
end
