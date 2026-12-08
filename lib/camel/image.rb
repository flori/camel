require 'base64'
require 'mime/types'

# Camel::Image
#
# Represents an image object that can be used in messages sent to the Camel API.
# The Image class provides methods to create image objects from various sources
# including base64 encoded strings, file paths, IO objects, and raw string data.
#
# @example Creating an image from a file path
#   image = Camel::Image.for_filename('path/to/image.jpg')
#
# @example Creating an image from a base64 string
#   image = Camel::Image.for_base64('base64encodedstring', path: 'image.jpg')
#
# @example Creating an image from a string
#   image = Camel::Image.for_string('raw image data')
#
# @example Creating an image from an IO object
#   File.open('path/to/image.jpg', 'rb') do |io|
#     image = Camel::Image.for_io(io, path: 'image.jpg')
#   end
class Camel::Image
  include Camel::DTO

  # Initializes a new Image object from a hash with `:data` and
  # optional `:path` keys.
  #
  # @param hash [ Hash ] must contain a `:data` key (base64 string);
  #   `:path` is optional
  def initialize(hash)
    @data, @path = hash.transform_keys(&:to_sym).values_at(:data, :path)
  end

  # The path attribute stores the file path associated with the image object.
  #
  # @return [ String, nil ] the path to the image file, or nil if not set
  attr_accessor :path

  # The data attribute reader returns the image data stored in the object.
  #
  # @return [ String ] the raw image data contained within the image object
  attr_reader :data

  class << self
    # Creates a new Image object from base64 encoded data.
    #
    # @param data [ String ] the base64 encoded image data
    # @param path [ String, nil ] the optional file path associated with the image
    #
    # @return [ Camel::Image ] a new Image instance initialized with the
    #   provided data and path
    def for_base64(data, path: nil)
      new(data:, path:)
    end

    # Creates a new Image object from a string by encoding it to base64.
    #
    # @param string [ String ] the raw string data to be converted into an image
    # @param path [ String, nil ] the optional file path associated with the image
    #
    # @return [ Camel::Image ] a new Image instance initialized with the
    #   encoded string data and optional path
    def for_string(string, path: nil)
      for_base64(Base64.strict_encode64(string), path:)
    end

    # Creates a new Image object from an IO object by reading its contents and
    # optionally setting a path.
    #
    # @param io [ IO ] the IO object to read image data from
    # @param path [ String, nil ] the optional file path associated with the image
    #
    # @return [ Camel::Image ] a new Image instance initialized with the IO
    #   object's data and optional path
    def for_io(io, path: nil)
      path ||= io.path
      for_string(io.read, path:)
    end

    # Creates a new Image object from a file path by opening the file in binary
    # mode and passing it to the for_io method.
    #
    # @param path [ String ] the file system path to the image file
    #
    # @return [ Camel::Image ] a new Image instance initialized with the
    #   contents of the file at the specified path
    def for_filename(path)
      File.open(path, 'rb') { |io| for_io(io, path:) }
    end

    # Converts an object into a {Camel::Image} instance.
    #
    # Accepts three shapes:
    #
    # - An existing `Camel::Image` — returned as-is.
    # - A `String` (legacy base64 payload) — wrapped via {for_base64}.
    # - A `Hash` with `:data`/`:path` keys (storage shape from {#as_json})
    #   — deserialized via `new`.
    #
    # This is the seam between the legacy `chat_start_*.json` format
    # (bare base64 strings in `images`) and the new storage format
    # (hashes). Call `Image.convert` on each element of `Message#images`
    # before building the OpenAI content-parts array via {#data_url}.
    #
    # @param object [ Camel::Image, String, Hash ] the object to convert
    # @return [ Camel::Image ] a fully-initialized Image ready for
    #   {#data_url}
    # @raise [ ArgumentError ] if the object is neither an Image, a
    #   String, nor a Hash
    def convert(object)
      if object.is_a?(self)
        object
      elsif string = object.ask_and_send(:to_str)
        for_base64(string)
      elsif hash = object.ask_and_send(:to_hash)
        from_hash(object)
      else
        raise ArgumentError,
          "cannot convert to #{self} from object of type #{object.class}"
      end
    end

    private :new
  end

  # The == method compares two Image objects for equality based on their data
  # contents.
  #
  # @param other [ Camel::Image ] the other Image object to compare against
  #
  # @return [ TrueClass, FalseClass ] true if both Image objects have identical
  #   data, false otherwise
  def ==(other)
    data == other.data
  end

  # Resolves the MIME type for this image using a three-tier fallback:
  #
  # 1. `MIME::Types.type_for(path)` when a file path is available.
  # 2. Magic-number sniffing of the base64 payload via {#sniff_mime}.
  # 3. `'image/jpeg'` as the universal default.
  #
  # Tier 2 exists for legacy serialized messages (e.g. `chat_start_*.json`)
  # where only base64 data is stored and no file path is available.
  #
  # @return [ String ] the detected MIME type (e.g. `'image/png'`)
  def mime_type
    my_mime_type = MIME::Types.type_for(path).first&.to_s.full? if path
    my_mime_type ||= sniff_mime(data) if data.full?
    my_mime_type || 'image/jpeg'
  end

  # Builds the OpenAI `data:` URI for this image.
  #
  # Resolves the MIME type via {#mime_type} and wraps the base64 payload
  # in the `data:<mime>;base64,<payload>` format expected by OpenAI vision
  # content parts inside `image_url.url`.
  #
  # @example
  #   image.data_url
  #   # => "data:image/jpeg;base64,/9j/4AAQ..."
  #
  # @return [ String ] the `data:` URI string
  def data_url
    "data:#{mime_type};base64,#{data}"
  end

  private

  # Sniffs the MIME type of a base64-encoded image by inspecting the
  # first 18 decoded bytes (magic numbers).
  #
  # Supported formats: JPEG, PNG, GIF, WebP, AVIF, HEIC/HEIF, BMP, TIFF.
  # Falls back to `'image/jpeg'` for unrecognized or undecodable data.
  #
  # @param data [ String ] base64-encoded image data
  # @return [ String ] the detected MIME type
  def sniff_mime(data)
    # Take first 24 base64 chars (a multiple of 4) to cleanly decode the first 18 bytes
    raw = Base64.decode64(data.to_s[0, 24])
    return 'image/jpeg' if raw.empty?

    if raw.start_with?("\xFF\xD8\xFF".b)
      'image/jpeg'
    elsif raw.start_with?("\x89PNG\r\n\x1A\n".b)
      'image/png'
    elsif raw.start_with?('GIF87a'.b, 'GIF89a'.b)
      'image/gif'
    elsif raw.bytesize >= 12 && raw.start_with?('RIFF'.b) && raw[8, 4] == 'WEBP'.b
      'image/webp'
    elsif raw.bytesize >= 12 && raw[4, 4] == 'ftyp'.b
      case raw[8, 4]
      when 'avif'.b, 'avis'.b
        'image/avif'
      when 'heic'.b, 'heix'.b, 'hevc'.b, 'hevx'.b
        'image/heic'
      when 'mif1'.b, 'msf1'.b
        'image/heif'
      else
        'image/jpeg'
      end
    elsif raw.start_with?('BM'.b)
      'image/bmp'
    elsif raw.start_with?("II*\x00".b, "MM\x00*".b)
      'image/tiff'
    else
      'image/jpeg'
    end
  rescue
    'image/jpeg'
  end
end
