describe Camel::Commands::Show do
  it 'can be instantiated' do
    show = described_class.new(model: 'tiny')
    expect(show).to be_a described_class
  end

  it 'exposes the model reader' do
    show = described_class.new(model: 'tiny')
    expect(show.model).to eq 'tiny'
  end

  it 'cannot be converted to JSON' do
    show = described_class.new(model: 'tiny')
    expect(show).not_to respond_to(:as_json)
  end

  it 'can perform' do
    show = described_class.new(model: 'tiny')
    show.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).with(
      method: :get, path: '/props?model=tiny', handler: Camel::Handlers::NOP, stream: false
    )
    show.perform(Camel::Handlers::NOP)
  end

  it 'yields an error response on EndpointNotFoundError' do
    show = described_class.new(model: 'tiny')
    show.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).and_raise(
      Camel::Errors::EndpointNotFoundError, '404 ""'
    )
    captured = nil
    show.perform(-> response { captured = response })
    expect(captured).to be_a(Camel::Response)
    expect(captured.error_class).to eq Camel::Errors::EndpointNotFoundError
    expect(captured.error).to eq '404 ""'
  end
end
