describe Camel::Client do
  let :base_url do
    'https://ai.foo.bar'
  end

  let :camel do
    described_class.new base_url:
  end

  it 'can be instantiated' do
    expect(camel).to be_a described_class
  end

  it 'can be instantiated with config' do
    config = Camel::Client::Config[base_url: base_url]
    client = described_class.configure_with(config)
    expect(client).to be_a described_class
    expect(client.base_url.to_s).to eq base_url
    expect(client.output).to be $stdout
  end

  it 'can be instantiated with config and api_key' do
    config = Camel::Client::Config[base_url: base_url, api_key: 'the-secret']
    client = described_class.configure_with(config).expose
    expect(client).to be_a described_class
    expect(client.base_url.to_s).to eq base_url
    expect(client.api_key).to eq 'the-secret'
    expect(client.headers).to include(
      'Authorization' => 'Bearer the-secret'
    )
  end

  it 'can be instantiated with config loaded from JSON' do
    config = Camel::Client::Config.load_from_json(asset('client.json'))
    config.base_url = base_url
    expect(config.read_timeout).to eq 3_600
    expect(config.connect_timeout).to eq 60
    client = described_class.configure_with(config)
    expect(client).to be_a described_class
    expect(client.base_url.to_s).to eq base_url
    expect(client.output).to be $stdout
    expect(client.instance_variable_get(:@connect_timeout)).to eq 60
    expect(client.instance_variable_get(:@read_timeout)).to eq 3_600
  end

  it 'can be configured via environment variable', protect_env: true do
    ENV.delete('CAMEL_URL')
    expect { described_class.new }.to raise_error(ArgumentError)
    ENV['CAMEL_URL'] = base_url
    expect(described_class.new).to be_a described_class
  end

  describe '#extract_ssl_verify_peer' do
    it 'can disable ssl peer verification' do
      expect(camel).to be_ssl_verify_peer
      client2 = described_class.new(
        base_url: 'https://ai.foo.bar?ssl_verify_peer=false'
      )
      expect(client2).not_to be_ssl_verify_peer
      expect(client2.base_url.to_s).to eq 'https://ai.foo.bar'
    end

    it 'ignores unknown query params and keeps base_url clean' do
      client = described_class.new(
        base_url: 'https://ai.foo.bar?foo=bar'
      )
      expect(client).to be_ssl_verify_peer
      expect(client.base_url.to_s).to eq 'https://ai.foo.bar?foo=bar'
    end

    it 'works w/out query params and keeps base_url clean' do
      client = described_class.new(
        base_url: 'https://ai.foo.bar'
      )
      expect(client).to be_ssl_verify_peer
      expect(client.base_url.to_s).to eq 'https://ai.foo.bar'
    end
  end

  describe '#provider' do
    it 'defaults to "llama"' do
      expect(camel.provider).to eq 'llama'
    end

    it 'accepts an explicit provider keyword argument' do
      client = described_class.new(base_url: 'https://ai.foo.bar', provider: 'openai')
      expect(client.provider).to eq 'openai'
    end

    it 'extracts provider from the base URL query string' do
      client = described_class.new(base_url: 'https://ai.foo.bar?provider=openai')
      expect(client.provider).to eq 'openai'
      expect(client.base_url.to_s).to eq 'https://ai.foo.bar'
    end

    it 'prefers the keyword argument over the URL param' do
      client = described_class.new(base_url: 'https://ai.foo.bar?provider=openai', provider: 'llama')
      expect(client.provider).to eq 'llama'
    end
  end

  it 'has a string representation' do
    expect(camel.to_s).to eq '#<Camel::Client@https://ai.foo.bar>'
  end

  let :excon do
    double('excon')
  end

  before do
    allow(Excon).to receive(:new).and_return(excon)
  end

  it 'can raise error based on status code 500' do
    expect(excon).to receive(:send).and_return(double(status: 500, body: '{}'))
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World')
    }.to raise_error(Camel::Errors::Error)
  end

  it 'includes the buffered body in streaming 400 errors' do
    error_body = '{"error":{"code":400,"
                      "message":"exceed_context_size_error"}}'
    allow(excon).to receive(:send) do |_method, args|
      args[:response_block].call(error_body, 0, 0)
      double(status: 400, body: '')
    end
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello', stream: true)
    }.to raise_error(Camel::Errors::BadRequestError, /exceed_context_size_error/)
  end

  it 'raises ContextSizeExceededError with n_ctx and n_prompt_tokens' do
    expect(excon).to receive(:send) do |_method, args|
      block = args[:response_block]
      block.call('{"error":{"type":"exceed_context_size_error",' \
                 '"message":"context overflow",' \
                 '"n_ctx":4096,"n_prompt_tokens":5000}}', 0, 0)
      double(status: 400, body: '')
    end
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello', stream: true)
    }.to raise_error do |err|
      expect(err).to be_a(Camel::Errors::ContextSizeExceededError)
      expect(err.n_ctx).to eq 4096
      expect(err.n_prompt_tokens).to eq 5000
    end
  end

  it 'raises ContextSizeExceededError with nil attrs when fields are absent' do
    expect(excon).to receive(:send) do |_method, args|
      block = args[:response_block]
      block.call('{"error":{"type":"exceed_context_size_error",' \
                 '"message":"context overflow"}}', 0, 0)
      double(status: 400, body: '')
    end
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello', stream: true)
    }.to raise_error do |err|
      expect(err.n_ctx).to be_nil
      expect(err.n_prompt_tokens).to be_nil
    end
  end

  it 'can raise error based on status code 400' do
    expect(excon).to receive(:send).and_return(double(status: 400, body: '{}'))
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World', think: true)
    }.to raise_error(Camel::Errors::BadRequestError)
  end

  describe '400 as 404: llama.cpp router returns 400 for missing models' do
    it 'raises NotFoundError when router reports model not found' do
      body = '{"error":{"code":400,"message":"model not found","type":"invalid_request_error"}}'
      expect(excon).to receive(:send).and_return(double(status: 400, body:))
      expect {
        camel.generate(model: 'nixda', prompt: 'Hello World')
      }.to raise_error(Camel::Errors::NotFoundError, /model .*not found/)
    end

    it 'raises NotFoundError for chat when router reports model not found' do
      body = '{"error":{"code":400,"message":"model not found","type":"invalid_request_error"}}'
      expect(excon).to receive(:send).and_return(double(status: 400, body:))
      expect {
        camel.chat(model: 'nope', messages: [{ role: 'user', content: 'hi' }])
      }.to raise_error(Camel::Errors::NotFoundError)
    end

    it 'still raises BadRequestError for non-model 400 errors' do
      body = '{"error":{"code":400,"message":"invalid parameters","type":"invalid_request_error"}}'
      expect(excon).to receive(:send).and_return(double(status: 400, body:))
      expect {
        camel.generate(model: 'tiny', prompt: 'Hello World')
      }.to raise_error(Camel::Errors::BadRequestError)
    end
  end

  it 'can raise error based on status code 404' do
    expect(excon).to receive(:send).and_return(double(status: 404, body: '{}'))
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World')
    }.to raise_error(Camel::Errors::EndpointNotFoundError)
  end

  it 'can raise error on connection error' do
    expect(excon).to receive(:post).and_raise Excon::Error::Socket
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World')
    }.to raise_error(Camel::Errors::SocketError)
  end

  it 'can raise error on timeout' do
    expect(excon).to receive(:post).and_raise Excon::Errors::Timeout
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World')
    }.to raise_error(Camel::Errors::TimeoutError)
  end

  it 'can raise a generic error' do
    expect(excon).to receive(:post).and_raise Excon::Errors::Error
    expect {
      camel.generate(model: 'tiny', prompt: 'Hello World')
    }.to raise_error(Camel::Errors::Error)
  end

  describe 'handlers' do
    let :body do
      %{{"models":[{"name":"tiny:latest","model":"tiny:latest","size":6654289920,"digest":"62757c860e01d552d4e46b09c6b8d5396ef9015210105427e05a8b27d7727ed2","details":{"parent_model":"","format":"gguf","family":"llama","families":["llama"],"parameter_size":"8.0B","quantization_level":"Q4_0"},"expires_at":"2024-08-05T10:56:26.588713988Z","size_vram":6654289920}]}}
    end

    let :expected_response do
      JSON.parse(body, object_class: Camel::Response)
    end

    before do
      allow(excon).to receive(:send).with(
        :get,
        body: nil,
        headers: hash_including(
          'Content-Type' => 'application/json; charset=utf-8',
        )
      ).and_return(double(status: 200, body:))
    end

    it 'can use procs directly' do
      response = nil
      camel.running { |r| response = r }
      expect(response).to eq expected_response
    end

    it 'can convert from handler instance to proc' do
      handler = Camel::Handlers::NOP.new
      expect(handler).to receive(:call).with(expected_response)
      camel.running(&handler)
    end

    it 'can convert from handler class to proc' do
      handler = Camel::Handlers::NOP
      expect_any_instance_of(handler).to receive(:call).with(expected_response)
      camel.running(&handler)
    end
  end

  describe 'performing' do
    it 'can generate without stream' do
      expect(excon).to receive(:send).with(
        :post,
        body:  '{"model":"tiny","messages":[{"role":"user","content":[{"type":"text","text":"Hello World"}]}]}',
        headers: hash_including(
          'Content-Type' => 'application/json; charset=utf-8',
        )
      ).and_return(double(status: 200, body: '{}'))
      camel.generate(model: 'tiny', prompt: 'Hello World')
    end

    it 'can soldier on with parse errors and output warning' do
      expect(excon).to receive(:send).with(
        :post,
        body:  '{"model":"tiny","messages":[{"role":"user","content":[{"type":"text","text":"Hello World"}]}]}',
        headers: hash_including(
          'Content-Type' => 'application/json; charset=utf-8',
        )
      ).and_return(double(status: 200, body: '{i am so broken}'))
      expect(camel).to receive(:warn).with(
        "Caught JSON::ParserError: expected object key, got 'i' at line 1 column 2"
      )
      expect(camel.generate(model: 'tiny', prompt: 'Hello World')).to be nil
    end

    it 'can generate with stream' do
      expect(excon).to receive(:send).with(
        :post,
        body:  '{"model":"tiny","messages":[{"role":"user","content":[{"type":"text","text":"Hello World"}]}],"stream":true}',
        headers: hash_including(
          'Content-Type' => 'application/json; charset=utf-8',
        ),
        response_block: an_instance_of(Proc)
      ).and_return(double(status: 200, body: '{}'))
      camel.generate(model: 'tiny', prompt: 'Hello World', stream: true)
    end
  end

  it 'can help' do
    expect($stdout).to receive(:puts).with(/Commands:.*?chat/)
    camel.help
  end

end
