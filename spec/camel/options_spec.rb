describe Camel::Options do
  let :options do
    described_class.new(
      temperature: 0.7,
      max_tokens:  512,
      top_p:       0.9,
    )
  end

  it 'can be instantiated' do
    expect(options).to be_a described_class
  end

  it 'can be configured by loading from JSON' do
    options = described_class.load_from_json(asset('options.json'))
    expect(options).to be_a described_class
    expect(options.seed).to eq(42)
    expect(options.max_tokens).to eq(1024)
    expect(options.temperature).to be_within(1E-6).of(0.666)
    expect(options.top_p).to be_within(0.001).of(0.95)
    expect(options.stop).to eq(['END'])
  end

  it 'can be empty' do
    expect(described_class.new).to be_empty
  end

  it 'can be used to cast hashes' do
    expect(described_class[{
      temperature: 0.7,
      max_tokens:  512,
    }]).to be_a described_class
  end

  it 'swallows unknown engine-specific keys' do
    options = described_class[{
      temperature: 0.7,
      num_ctx:     8192,
      top_k:       40,
    }]
    expect(options.temperature).to be_within(1E-6).of(0.7)
    expect(options.as_json).to eq(temperature: 0.7)
  end

  it 'throws error for invalid types' do
    expect { described_class.new(temperature: Class.new) }
      .to raise_error(TypeError)
  end

  it 'throws error for invalid stop values' do
    expect { described_class.new(stop: [ 42 ]) }
      .to raise_error(TypeError)
  end
end
