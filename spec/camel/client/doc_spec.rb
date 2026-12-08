describe Camel::Client::Doc do
  it 'can document commands' do
    expect(Camel::Client::Doc.new(:generate).to_s)
      .to match(/developers\.openai\.com/)
  end

  it 'defaults to the whole API document' do
    expect(Camel::Client::Doc.new(:nix).to_s)
      .to match(%r(flori/camel/.*README.md))
  end
end
