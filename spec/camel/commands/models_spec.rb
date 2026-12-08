describe Camel::Commands::Models do
  let(:models) { described_class.new }

  it 'can be instantiated' do
    expect(models).to be_a described_class
  end

  it 'cannot be converted to JSON' do
    expect(models).not_to respond_to(:as_json)
  end

  it 'can perform' do
    models.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).
      with(method: :get, path: '/v1/models', stream: false, handler: Camel::Handlers::NOP)
    models.perform(Camel::Handlers::NOP)
  end
end
