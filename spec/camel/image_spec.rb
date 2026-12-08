describe Camel::Image do
  let :image do
    described_class.for_filename(asset('kitten.jpg'))
  end

  it 'can be instantiated' do
    expect(image).to be_a described_class
  end

  it 'can be equal or not' do
    expect(image).not_to eq described_class.for_string('')
    expect(image).to eq described_class.for_filename(asset('kitten.jpg'))
  end

  it 'cannot be created via .new' do
    expect {
      described_class.new('nix')
    }.to raise_error NoMethodError
  end

  it 'can be converted to base64 string' do
    expect(image.to_s).to include 'Camel::Image'
  end

  it 'tracks path of file' do
    expect(image.path).to eq asset('kitten.jpg')
  end

  describe '#as_json' do
    it 'returns the storage shape' do
      expect(image.as_json).to eq(data: image.data, path: image.path)
    end

    it 'omits path when nil' do
      img = described_class.for_base64('aGVsbG8=')
      expect(img.as_json).to eq(data: 'aGVsbG8=')
    end
  end

  describe '#to_json' do
    it 'serializes the storage shape' do
      expect(image.to_json).to eq(
        JSON.generate(path: image.path, data: image.data)
      )
    end
  end

  describe '#mime_type' do
    it 'resolves from path' do
      expect(image.mime_type).to eq 'image/jpeg'
    end

    it 'sniffs from base64 data when path is nil' do
      jpeg_b64 = Base64.strict_encode64("\xFF\xD8\xFF\xE0".b)
      img = described_class.for_base64(jpeg_b64)
      expect(img.mime_type).to eq 'image/jpeg'
    end

    it 'sniffs PNG magic bytes' do
      png_b64 = Base64.strict_encode64("\x89PNG\r\n\x1A\n".b)
      img = described_class.for_base64(png_b64)
      expect(img.mime_type).to eq 'image/png'
    end

    it 'sniffs GIF magic bytes' do
      gif_b64 = Base64.strict_encode64('GIF89a' .b)
      img = described_class.for_base64(gif_b64)
      expect(img.mime_type).to eq 'image/gif'
    end

    it 'falls back to image/jpeg for empty data' do
      img = described_class.for_base64('')
      expect(img.mime_type).to eq 'image/jpeg'
    end
  end

  describe '#data_url' do
    it 'builds a data URI with resolved mime type' do
      expect(image.data_url).to start_with 'data:image/jpeg;base64,'
      expect(image.data_url).to end_with image.data
    end
  end

  describe '.convert' do
    it 'returns an Image as-is' do
      expect(described_class.convert(image)).to be image
    end

    it 'wraps a legacy base64 string' do
      result = described_class.convert('aGVsbG8=')
      expect(result).to be_a described_class
      expect(result.data).to eq 'aGVsbG8='
      expect(result.path).to be nil
    end

    it 'deserializes a storage hash' do
      result = described_class.convert(data: 'aGVsbG8=', path: 'x.png')
      expect(result).to be_a described_class
      expect(result.data).to eq 'aGVsbG8='
      expect(result.path).to eq 'x.png'
    end

    it 'raises ArgumentError for unknown types' do
      expect {
        described_class.convert(42)
      }.to raise_error(ArgumentError, /cannot convert/)
    end
  end
end
