describe Camel::Commands::Version do
  let :version do
    described_class.new
  end

  it 'can be instantiated' do
    expect(version).to be_a described_class
  end

  it 'cannot be converted to JSON' do
    expect(version).not_to respond_to(:as_json)
  end

  it 'can perform' do
    version.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).
      with(
        method: :get, path: '/api/version', handler: Camel::Handlers::NOP,
        stream: false
      )
    version.perform(Camel::Handlers::NOP)
  end

  it 'yields a dummy version on EndpointNotFoundError' do
    version.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).and_raise(
      Camel::Errors::EndpointNotFoundError, '404 ""'
    )
    captured = nil
    version.perform(-> response { captured = response })
    expect(captured).to be_a(Camel::Response)
    expect(captured.version).to eq '0.0.0'
    expect(captured.error_class).to eq Camel::Errors::EndpointNotFoundError
    expect(captured.error).to eq '404 ""'
  end
end
