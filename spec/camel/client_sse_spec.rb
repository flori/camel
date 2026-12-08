# Specs for SSE parsing and OpenAI→Ollama normalization in Camel::Client.
#
# The integration test drives the real response_block buffer by invoking it
# with fixture chunks split in the middle of a data line, proving that TCP
# chunk boundaries do not break JSON/SSE reassembly.
describe Camel::Client do
  let(:base_url) { 'https://ai.foo.bar' }
  let(:camel)    { described_class.new(base_url:) }

  let(:excon)    { double('excon') }
  before { allow(Excon).to receive(:new).and_return(excon) }

  def parse_sse(line)
    camel.send(:parse_sse, line)
  end

  describe '#parse_sse' do
    it 'returns nil for blank lines' do
      expect(parse_sse('')).to be_nil
      expect(parse_sse("\n")).to be_nil
    end

    it 'returns nil for the [DONE] sentinel' do
      expect(parse_sse('data: [DONE]')).to be_nil
    end

    it 'returns nil for comment lines (keep-alives per the SSE spec)' do
      expect(parse_sse(':')).to be_nil
      expect(parse_sse(': ping')).to be_nil
      expect(parse_sse(': keepalive')).to be_nil
    end

    it 'normalizes a content chunk into Ollama shape' do
      line = 'data: {"choices":[{"finish_reason":null,"delta":{"role":"assistant","content":"Hi"}}]}'
      response = parse_sse(line)
      expect(response.message.content).to eq 'Hi'
      expect(response.message.role).to eq 'assistant'
      expect(response.done).to eq false
      expect(response.to_hash).not_to have_key(:choices)
    end

    it 'maps reasoning_content to message.thinking' do
      line = 'data: {"choices":[{"finish_reason":null,"delta":{"reasoning_content":"hmm"}}]}'
      expect(parse_sse(line).message.thinking).to eq 'hmm'
    end

    it 'maps reasoning to message.thinking (Ollama field name)' do
      line = 'data: {"choices":[{"finish_reason":null,"delta":{"reasoning":"hmm"}}]}'
      expect(parse_sse(line).message.thinking).to eq 'hmm'
    end

    it 'sets done=true when finish_reason is present' do
      line = 'data: {"choices":[{"finish_reason":"stop","delta":{}}]}'
      expect(parse_sse(line).done).to eq true
    end

    it 'passes through non-chat responses unchanged' do
      line = 'data: {"models":[{"name":"tiny"}]}'
      response = parse_sse(line)
      expect(response.models.first.name).to eq 'tiny'
      expect(response.to_hash).not_to have_key(:message)
    end
  end

  describe 'chat streaming (integration)' do
    let(:fixture) { File.read(asset('sse_chat_stream.txt')) }

    before do
      # Split the fixture mid-line to exercise buffer reassembly.
      @mid = 100
      allow(excon).to receive(:send) do |_method, args|
        block  = args[:response_block]
        block.call(fixture[0...@mid], 0, 0)
        block.call(fixture[@mid..], 0, 0)
        double(status: 200, body: '')
      end
    end

    it 'reassembles chunks and normalizes every event' do
      responses = []
      camel.chat(
        model: 'tiny', stream: true,
        messages: [{ role: 'user', content: 'Say hi' }]
      ) { |r| responses << r }

      expect(responses).not_to be_empty
      # Every normalized response drops the OpenAI choices wrapper.
expect(responses.map { |r| r.to_hash.key?(:choices) }).to all(be(false))
      # First event carries the assistant role.
      expect(responses.first.message.role).to eq 'assistant'
      # Thinking chunks survive as message.thinking.
      thinking = responses.filter_map { |r| r.message.thinking }
      expect(thinking).to include('Thinking')
      # Terminal event: done + llama.cpp timings pass-through.
      expect(responses.last.done).to eq true
      expect(responses.last.timings).to be_a(Camel::Response)
    end

    it 'rebuilds identically whether the line arrives whole or split' do
      whole = []
      allow(excon).to receive(:send) do |_method, args|
        args[:response_block].call(fixture, 0, 0)
        double(status: 200, body: '')
      end
      camel.chat(model: 'tiny', stream: true, messages: [{ role: 'user', content: 'x' }]) { |r| whole << r }

      split = []
      allow(excon).to receive(:send) do |_method, args|
        fixture.each_char { |c| args[:response_block].call(c, 0, 0) }
        double(status: 200, body: '')
      end
      camel.chat(model: 'tiny', stream: true, messages: [{ role: 'user', content: 'x' }]) { |r| split << r }

      expect(split.map(&:to_hash)).to eq whole.map(&:to_hash)
    end
  end

  describe '#accumulate_tool_calls' do
    def sse(line)
      parse_sse(line)
    end

    def accumulate(line, acc)
      camel.send(:accumulate_tool_calls, sse(line), acc)
    end

    let(:line_name) do
      'data: {"choices":[{"finish_reason":null,"delta":{"role":"assistant",' \
      '"tool_calls":[{"id":"1","type":"function",' \
      '"function":{"name":"get_weather"}}]}}]}'
    end

    let(:line_args_a) do
      'data: {"choices":[{"finish_reason":null,"delta":' \
      '{"tool_calls":[{"function":{"arguments":"{\"location\""}}]}}]}'
    end

    let(:line_args_b) do
      'data: {"choices":[{"finish_reason":null,"delta":' \
      '{"tool_calls":[{"function":{"arguments":": \\"Berlin\\"}"}}]}}]}'
    end

    let(:line_done) do
      'data: {"choices":[{"finish_reason":"tool_calls","delta":{}}]}'
    end

    it 'passes through non-tool-call chunks unchanged' do
      line = 'data: {"choices":[{"finish_reason":null,' \
             '"delta":{"role":"assistant","content":"Hi"}}]}'
      acc = {}
      response = accumulate(line, acc)
      expect(acc).to be_empty
      expect(response.message.tool_calls).to be_nil
      expect(response.message.content).to eq 'Hi'
    end

    it 'accumulates tool_calls fragments across chunks by index' do
      acc = {}
      r1 = accumulate(line_name,  acc)
      r2 = accumulate(line_args_a, acc)
      r3 = accumulate(line_args_b, acc)

      # Every yielded response is GenericObject-navigable and carries the
      # complete-so-far name (regression: fragments used to lose it).
      [r1, r2, r3].each do |r|
        expect(r.message.tool_calls.first).to be_a(JSON::GenericObject)
        expect(r.message.tool_calls.first.function.name).to eq 'get_weather'
      end

      # Arguments concatenate as a plain string until the done-chunk.
      expect(r1.message.tool_calls.first.function.arguments).to eq ''
      expect(r2.message.tool_calls.first.function.arguments).to eq '{"location"'
      expect(r3.message.tool_calls.first.function.arguments).to eq '{"location": "Berlin"}'
    end

    it 'parses accumulated arguments into a GenericObject on the done-chunk' do
      acc = {}
      accumulate(line_name,  acc)
      accumulate(line_args_a, acc)
      accumulate(line_args_b, acc)
      r4 = accumulate(line_done, acc)

      expect(r4.done).to eq true
      args = r4.message.tool_calls.first.function.arguments
      expect(args).to be_a(JSON::GenericObject)
      expect(args.location).to eq 'Berlin'
    end

    it 'emits the accumulated set even when the done-chunk delta is empty' do
      acc = {}
      accumulate(line_name, acc)
      r4 = accumulate(line_done, acc)

      # No fragments in the done-chunk, but the assembled call still ships.
      expect(r4.message.tool_calls.first.function.name).to eq 'get_weather'
    end

    it 'keeps truncated arguments as a string when the stream was cut short' do
      # Regression: the upstream engine died mid tool-call, so the
      # accumulated arguments are invalid JSON. The done-chunk must not
      # raise (excon would misreport it as a socket error) but keep the
      # raw string for inspection.
      line_trunc = 'data: {"choices":[{"finish_reason":null,"delta":' \
                   '{"tool_calls":[{"function":{"arguments":' \
                   '"{\\"path\\":\\"/home/flori/scm/ai-stac"}}]}}]}'
      acc = {}
      expect { accumulate(line_trunc, acc) }.not_to raise_error

      # Capture the expected warn emitted on the done-chunk.
      old_stderr = $stderr
      $stderr = StringIO.new
      begin
        r_done = accumulate(line_done, acc)
      ensure
        err = $stderr.string
        $stderr = old_stderr
      end
      expect(err).to include('Ignoring unparseable tool-call arguments')
      args = r_done.message.tool_calls.first.function.arguments
      expect(args).to eq '{"path":"/home/flori/scm/ai-stac'
    end

    it 'accumulates multiple parallel tool calls independently by index' do
      line_two = 'data: {"choices":[{"finish_reason":null,"delta":' \
                 '{"tool_calls":[' \
                 '{"id":"1","type":"function","function":{"name":"get_weather"}},' \
                 '{"id":"2","type":"function","function":{"name":"get_time"}}' \
                 ']}}]}'
      acc = {}
      accumulate(line_two, acc)
      r_done = accumulate(line_done, acc)

      calls = r_done.message.tool_calls
      expect(calls.size).to eq 2
      expect(calls.first.function.name).to eq 'get_weather'
      expect(calls.last.function.name).to eq 'get_time'
    end

    it 'slots parallel calls by explicit index even when positions collide' do
      # llama.cpp-style streams: each call arrives as its own
      # single-element tool_calls array (position always 0),
      # disambiguated by the explicit index field.
      line_fetch = 'data: {"choices":[{"finish_reason":null,"delta":' \
                   '{"tool_calls":[{"index":0,"id":"1","type":"function",' \
                   '"function":{"name":"web_fetch","arguments":"{\"url\":' \
                   '\"https://example.com\""}}]}}]}'
      line_grep  = 'data: {"choices":[{"finish_reason":null,"delta":' \
                   '{"tool_calls":[{"index":1,"id":"2","type":"function",' \
                   '"function":{"name":"execute_grep","arguments":' \
                   '"{\"pattern\":\"foo\"}"}}]}}]}'
      acc = {}
      accumulate(line_fetch, acc)
      accumulate(line_grep,  acc)
      r_done = accumulate(line_done, acc)

      calls = r_done.message.tool_calls
      expect(calls.size).to eq 2
      expect(calls.first.function.name).to eq 'web_fetch'
      expect(calls.last.function.name).to eq 'execute_grep'
      expect(calls.last.function.arguments).to be_a(JSON::GenericObject)
      expect(calls.last.function.arguments.pattern).to eq 'foo'
    end

    it 'splits parallel calls without indices when a fresh id arrives' do
      # Same llama.cpp-style single-element chunks, but with no index
      # field at all: the fresh id must start a new slot instead of
      # concatenating arguments into the occupied one.
      line_fetch = 'data: {"choices":[{"finish_reason":null,"delta":' \
                   '{"tool_calls":[{"id":"1","type":"function",' \
                   '"function":{"name":"web_fetch","arguments":"{\"url\":' \
                   '\"https://example.com\""}}]}}]}'
      line_grep  = 'data: {"choices":[{"finish_reason":null,"delta":' \
                   '{"tool_calls":[{"id":"2","type":"function",' \
                   '"function":{"name":"execute_grep","arguments":' \
                   '"{\"pattern\":\"foo\"}"}}]}}]}'
      acc = {}
      accumulate(line_fetch, acc)
      accumulate(line_grep,  acc)
      r_done = accumulate(line_done, acc)

      calls = r_done.message.tool_calls
      expect(calls.size).to eq 2
      expect(calls.first.function.name).to eq 'web_fetch'
      expect(calls.last.function.name).to eq 'execute_grep'
      expect(calls.last.function.arguments).to be_a(JSON::GenericObject)
      expect(calls.last.function.arguments.pattern).to eq 'foo'
    end
  end
end
