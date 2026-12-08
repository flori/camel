describe Camel::Commands::Running do
  let :running do
    described_class.new
  end

  it 'can be instantiated' do
    expect(running).to be_a described_class
  end

  it 'cannot be converted to JSON' do
    expect(running).not_to respond_to(:as_json)
  end

  it 'can perform' do
    running.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).with(
      method: :get, path: '/running', handler: Camel::Handlers::NOP,
      stream: false
    )
    running.perform(Camel::Handlers::NOP)
  end

  it 'yields an empty running list on EndpointNotFoundError' do
    running.client = camel = double('Camel::Client')
    expect(camel).to receive(:request).and_raise(
      Camel::Errors::EndpointNotFoundError, '404 ""'
    )
    captured = nil
    running.perform(-> response { captured = response })
    expect(captured).to be_a(Camel::Response)
    expect(captured.running).to eq []
    expect(captured.error_class).to eq Camel::Errors::EndpointNotFoundError
    expect(captured.error).to eq '404 ""'
  end
end
