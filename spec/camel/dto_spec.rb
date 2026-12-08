describe Camel::DTO do
  let :klass do
    Class.new do
      include Camel::DTO

      attr_reader :name, :count, :tags, :props, :nested

      def initialize(name: nil, count: nil, tags: nil, props: nil, nested: nil)
        @name, @count, @tags, @props, @nested =
          name, count, tags, props, nested
      end
    end
  end

  let :child do
    Class.new do
      include Camel::DTO

      attr_reader :value

      def initialize(value: nil)
        @value = value
      end
    end
  end

  let :circular do
    Class.new do
      include Camel::DTO

      attr_reader :ref

      def initialize(ref: nil)
        @ref = ref
      end
    end
  end

  it 'starts with an empty attributes Set on include' do
    bare = Class.new { include Camel::DTO }
    expect(bare.attributes).to be_a Set
    expect(bare.attributes).to be_empty
  end

  it 'registers attr_reader names in the attributes Set' do
    expect(klass.attributes).to be_a Set
    expect(klass.attributes).to include(:name, :count, :tags, :props, :nested)
  end

  it 'symbolizes attribute names' do
    expect(klass.attributes).to include(:name)
    expect(klass.attributes).not_to include('name')
  end

  context '.from_hash' do
    it 'symbolizes keys and instantiates' do
      instance = klass.from_hash('name' => 'x', 'count' => 5)
      expect(instance).to be_a(klass)
      expect(instance.name).to eq('x')
      expect(instance.count).to eq(5)
    end
  end

  context '#to_hash' do
    it 'includes only registered attributes' do
      instance = klass.new(name: 'x', count: 3)
      expect(instance.to_hash).to eq(name: 'x', count: 3)
    end

    it 'rejects nil values' do
      instance = klass.new(name: 'x')
      expect(instance.to_hash).not_to have_key(:count)
      expect(instance.to_hash).not_to have_key(:nested)
    end

    it 'keeps empty collections' do
      instance = klass.new(name: 'x', tags: [], props: {})
      expect(instance.to_hash).to include(tags: [], props: {})
    end
  end

  context '#as_json' do
    it 'collapses nested DTOs into plain hashes' do
      nested = child.new(value: 42)
      instance = klass.new(name: 'a', nested: nested)
      result = instance.as_json
      expect(result[:nested]).to eq(value: 42)
      expect(result[:nested]).to be_a(Hash)
      expect(result[:nested]).not_to be_a(child)
    end

    it 'marks circular references' do
      instance = circular.new
      instance.instance_variable_set(:@ref, instance)
      expect(instance.as_json).to eq(ref: '[Circular Reference]')
    end
  end

  context '#==' do
    it 'compares by JSON representation' do
      expect(klass.new(name: 'x', count: 1)).to eq(
        klass.new(name: 'x', count: 1)
      )
      expect(klass.new(name: 'x')).not_to eq(klass.new(name: 'y'))
    end
  end

  context '#empty?' do
    it 'is true when no attributes are set' do
      expect(klass.new).to be_empty
    end

    it 'is false once an attribute is set' do
      expect(klass.new(name: 'x')).not_to be_empty
    end
  end

  context '#to_json' do
    it 'serializes as_json' do
      instance = klass.new(name: 'x', count: 3)
      expect(instance.to_json).to be_a(String)
      expect(JSON.parse(instance.to_json, symbolize_names: true)).
        to eq(instance.as_json)
    end
  end

  context '#as_array_of_hashes' do
    let :instance do
      klass.new(name: 'x')
    end

    it 'wraps a to_hash object in an array' do
      expect(instance.as_array_of_hashes(instance)).to eq([{ name: 'x' }])
    end

    it 'maps a to_ary object to hashes' do
      expect(instance.as_array_of_hashes([instance, instance])).to eq(
        [{ name: 'x' }, { name: 'x' }]
      )
    end

    it 'returns nil for plain objects' do
      expect(instance.as_array_of_hashes(42)).to be_nil
    end
  end

  context '#as_hash' do
    let :instance do
      klass.new(name: 'x')
    end

    it 'delegates to to_hash' do
      expect(instance.as_hash(instance)).to eq(instance.to_hash)
    end

    it 'returns nil for nil' do
      expect(instance.as_hash(nil)).to be_nil
    end
  end

  context '#as_array' do
    it 'returns nil for nil' do
      expect(klass.new.as_array(nil)).to be_nil
    end

    it 'unwraps to_ary objects' do
      expect(klass.new.as_array([1, 2, 3])).to eq([1, 2, 3])
    end

    it 'wraps plain objects in an array' do
      expect(klass.new.as_array(42)).to eq([42])
    end
  end
end
