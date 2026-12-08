# Camel - Ruby Client Library for OpenAI-Compatible LLM Engines

## Description

Camel is a Ruby library gem that provides a client interface to interact with
any **OpenAI-compatible** inference engine — [llama.cpp](https://github.com/ggml-org/llama.cpp)'s
`llama-server`, [llama-swap](https://github.com/mostlygeek/llama-swap), vLLM,
LM Studio, or a remote OpenAI endpoint — via the
[OpenAI wire protocol](https://platform.openai.com/docs/api-reference).

It speaks OpenAI request/response shapes but normalizes every response into a
single, flat shape that its handlers and downstream consumers (e.g.
`camel_chat`) can read uniformly — regardless of which engine sits behind the
URL.

## Documentation

Complete API documentation is available at: [GitHub.io](https://flori.github.io/camel/)

## Installation (gem & bundler)

To install Camel, you can use the following methods:

1. Type

```bash
gem install camel
```

in your terminal.

1. Or add the line

```bash
gem 'camel'
```

to your Gemfile and run `bundle install` in your terminal.

## Usage

In your own software the library can be used as shown in these examples:

### Basic Usage

```ruby
require 'camel'
include Camel

# Call directly with settings as keywords
camel = Client.new(base_url: 'http://localhost:9292')

messages = Message.new(role: 'user', content: 'Why is the sky blue?')
camel.chat(model: 'tiny', stream: true, messages:, &Print)
```

### Using Configuration Object

```ruby
require 'camel'
include Camel

# Create a configuration object with desired settings
config = Client::Config[
  base_url: 'http://localhost:9292',
  output: $stdout,
  connect_timeout: 15,
  read_timeout: 300
]
# Or config = Client::Config.load_from_json('path/to/client.json')

# Initialize client using the configuration
camel = Client.configure_with(config)

messages = Message.new(role: 'user', content: 'Why is the sky blue?')
camel.chat(model: 'tiny', stream: true, messages:, &Print)
```

### Selecting a Provider Dialect

The `think:` parameter is serialized differently per engine. Pass `provider:`
to the client (or embed it in the `base_url` as `?provider=openai`) to select
the wire shape:

```ruby
# llama dialect (default) — emits chat_template_kwargs
camel = Client.new(base_url: 'http://localhost:9292', provider: 'llama')

# openai dialect — emits top-level reasoning_effort
camel = Client.new(base_url: 'https://api.openai.com/v1', provider: 'openai')
```

## Try out things in camel\_console

This is an interactive console where you can try out the different commands
provided by a `Camel::Client` instance. For example, this command generates a
response and displays it on the screen using the Markdown handler:

```bash
camel_console
Commands: chat,embeddings,generate,help,models,running,show,version
>> generate(model: 'tiny', stream: true, prompt: 'tell story w/ emoji and markdown', &Markdown)
```

> **The Quest for the Golden Coconut 🌴**
>
> In a small village nestled between two great palm trees 🌳, there lived a
> brave adventurer named Alex 👦. […]

## API

This Camel library provides commands to interact with the OpenAI-compatible
inference engine.

### Handlers

Every command can be passed a handler that responds to `to_proc` that returns a
lambda expression of the form `-> response { … }` to handle the responses:

```ruby
generate(model: 'tiny', stream: true, prompt: 'Why is the sky blue?', &Print)
```

```ruby
generate(model: 'tiny', stream: true, prompt: 'Why is the sky blue?', &Print.new)
```

```ruby
generate(model: 'tiny', stream: true, prompt: 'Why is the sky blue?') { |r| print r.response }
```

```ruby
generate(model: 'tiny', stream: true, prompt: 'Why is the sky blue?', &-> r { print r.response })
```

The following standard handlers are available for the commands below:

| Handler | Description |
| :-----: | :---------- |
| **Collector** | collects all responses in an array and returns it as `result`. |
| **Single** | see **Collector** above, returns a single response directly, though, unless there has been more than one. |
| **DumpJSON** | dumps all responses as JSON to `output`. |
| **DumpYAML** | dumps all responses as YAML to `output`. |
| **Print** | prints the responses to the display for _chat/generate_. |
| **Markdown** | _constantly_ prints the responses to the display as ANSI markdown for _chat/generate_. |
| **Say** | use say command to speak (defaults to voice _Samantha_). |
| **NOP** | does nothing, neither printing to the output nor returning the result. |

Their `output` IO handle can be changed by e. g. passing `Print.new(output:
io)` with `io` as the IO handle to the _generate_ command.

If you don't pass a handler explicitly, either the `stream_handler` is chosen
if the command expects a streaming response or the `default_handler` otherwise.
See the following command descriptions to find out what these defaults are for
each command. These commands can be tried out directly in the `camel_console`.

### Chat

`default_handler` is **Single**, `stream_handler` is **Collector**,
`stream` is false by default.

```ruby
chat(model: 'tiny', stream: true, messages: { role: 'user', content: 'Why is the sky blue (no markdown)?' }, &Print)
```

### Generate

`default_handler` is **Single**, `stream_handler` is **Collector**,
`stream` is false by default.

```ruby
generate(model: 'tiny', stream: true, prompt: 'Use markdown – Why is the sky blue?', &Markdown)
```

`generate` also accepts a `system:` prompt and an `images:` array, folding them
into a single or two-message chat request:

```ruby
generate(model: 'tiny', system: 'Describe briefly.', prompt: 'What is this?',
         images: [ Image.for_filename('spec/assets/kitten.jpg') ], &Markdown)
```

### models

`default_handler` is **Single**, streaming is not possible.

```ruby
models.data.map(&:id) # => ["tiny", "small", "medium", …]
```

### show

`default_handler` is **Single**, streaming is not possible.

Fetches a model's runtime properties (chat template, generation defaults,
`chat_template_caps`) from a llama.cpp engine via `/props?model=<id>`. On
engines without that endpoint a response carrying `error_class:` is returned
instead of raising.

```ruby
show(model: 'tiny', &DumpJSON)
```

### running

`default_handler` is **Single**, streaming is not possible.

Lists the models currently loaded on a llama-swap engine. Returns an empty
`running` list on engines without the `/running` endpoint.

```ruby
running.running.map(&:name) # => ["tiny", …]
```

### embeddings

`default_handler` is **Single**, streaming is not possible.

Accepts a single String or an Array of Strings (batch) as `input`. The response
passes through untouched, so read the vectors via `.data.map(&:embedding)`.

```ruby
embeddings(model: 'qwen3-embedding-q8', input: 'The sky is blue because of Rayleigh scattering', &DumpJSON)
```

```ruby
embeddings(model: 'qwen3-embedding-q8', input: ['The sky is blue', 'The grass is green'])
```

### version

`default_handler` is **Single**, streaming is not possible.

```ruby
version.version => "v286"
```

## Auxiliary objects

The following objects are provided to interact with the engine. You can
run all of the examples in the `camel_console`.

### Message

Messages can be created by using the **Message** class:

```ruby
message = Message.new role: 'user', content: 'hello world'
```

### Image

If you want to add images to the message, you can use the **Image** class

```ruby
image = Image.for_string("the-image")
message = Message.new role: 'user', content: 'hello world', images: [ image ]
```

It's possible to create an **Image** object via `for_base64(data)`,
`for_string(string)`, `for_io(io)`, or `for_filename(path)` class methods.
`Image#data_url` builds the OpenAI `data:<mime>;base64,…` URI used inside the
vision content parts.

### Options

For `chat` and `generate` commands it's possible to pass an **Options** object
to configure the OpenAI sampling parameters (`temperature`, `top_p`,
`max_tokens`, `frequency_penalty`, `presence_penalty`, `stop`, `seed`) for the
running model. Engine-specific parameters (`top_k`, `min_p`, `num_gpu`, …)
belong in the `llama.cpp` executable flags or the llama-swap YAML config, not in
the request. To set the `temperature` you can:

```ruby
options = Options.new(temperature: 0.999)
generate(model: 'tiny', options:, prompt: 'I am almost 0.5 years old and you are a teletubby.', &Print)
```

The class does some rudimentary type checking for the parameters as well.

### Tool… calling

You can use the provided `Tool`, `Tool::Function`,
`Tool::Function::Parameters`, and `Tool::Function::Parameters::Property`
classes to define tool functions in models that support it.

```ruby
def message(location)
  Message.new(role: 'user', content: "What is the weather today in %s?" % location)
end

tools = Tool.new(
  type: 'function',
  function: Tool::Function.new(
    name: 'get_current_weather',
    description: 'Get the current weather for a location',
    parameters: Tool::Function::Parameters.new(
      type: 'object',
      properties: {
        location: Tool::Function::Parameters::Property.new(
          type: 'string',
          description: 'The location to get the weather for, e.g. San Francisco, CA'
        ),
        temperature_unit: Tool::Function::Parameters::Property.new(
          type: 'string',
          description: "The unit to return the temperature in, either 'celsius' or 'fahrenheit'",
          enum: %w[ celsius fahrenheit ]
        ),
      },
      required: %w[ location temperature_unit ]
    )
  )
)
camel.chat(model: 'tiny', stream: false, messages: message('The City of Love'), tools:).message&.tool_calls
```

During streaming, tool-call fragments are accumulated per call and re-wrapped
into complete objects; on the final chunk the `arguments` string is parsed into
a `JSON::GenericObject` so you can use method access on them.

## Errors

The library raises `Camel::Errors::NotFoundError` when a model is not found
(though `show`, `running`, and `version` swallow a missing *endpoint* and
return a graceful `Response` instead):

```ruby
(show(model: 'nixda', &DumpJSON) rescue $!).class #=> Camel::Errors::NotFoundError
```

A `Camel::Errors::BadRequestError` is raised on HTTP 400, with a more specific
`Camel::Errors::ContextSizeExceededError` when the server reports that the
rendered prompt exceeds the model's context window.

If `Camel::Errors::TimeoutError` is raised, it might help to increase the
`connect_timeout`, `read_timeout` and `write_timeout` parameters of the
`Camel::Client` instance. Socket-level failures raise
`Camel::Errors::SocketError`.

For more generic errors a `Camel::Errors::Error` is raised.

## Other executables

### camel\_cli

The `camel_cli` executable is a command-line interface for interacting with the
engine. It allows you to generate text and send images using a variety of
options.

#### Usage

```bash
Usage: camel_cli [OPTIONS]

  -u URL         the camel base url, $CAMEL_URL
  -c CLIENT      the camel client config (JSON), $CAMEL_CLIENT
  -m MODEL       the camel model to chat with, $CAMEL_MODEL
  -M OPTIONS     the camel model options (JSON), $CAMEL_MODEL_OPTIONS
  -s SYSTEM      the system prompt as plain text, $CAMEL_SYSTEM
  -p PROMPT      the user prompt as plain text, $CAMEL_PROMPT
                 if it contains %{stdin} it is substituted by stdin input
  -P VARIABLE    sets prompt var %{foo} to "bar" if VARIABLE is foo=bar
  -H HANDLER     the handler to use for the response, defaults to Print
  -I IMAGE       image is sent to the (visual) model (can be used many times)
  -S             use streaming for generation
  -T [LEVEL]     think mode: 'true', 'false' (the default),
                             'nil' (server default), or effort string
  -d             enable debug mode
  -i             display engine version information
  -h             this help
```

#### Environment Variables

* `CAMEL_URL`: The engine base URL.
* `CAMEL_CLIENT`: The client config (JSON).
* `CAMEL_MODEL`: The model to chat with.
* `CAMEL_MODEL_OPTIONS`: The model options (JSON).
* `CAMEL_SYSTEM`: The system prompt to use as plain text.
* `CAMEL_PROMPT`: The user prompt to use as plain text.

#### Image Support

The `camel_cli` tool supports sending images to visual models. This enables
multimodal interactions where you can provide visual context to language
models.

**Basic Usage:**
```bash
camel_cli -m tiny -I image.jpg -p "Describe what you see in this image"
```

**Multiple Images:**
```bash
camel_cli -m tiny -I image1.jpg -I image2.png -p "Compare these images"
```

#### stdin Substitution

The `%{stdin}` token in `-p` is replaced with everything piped on stdin.
This makes `camel_cli` a natural fit for shell pipelines:

```bash
git diff HEAD^.. | camel_cli -p 'Output a commit message for %{stdin}'
```

When you pass `-H ChatStart`, a `chat_start_*.json` file is written to the
temp dir containing the user and assistant messages, so you can continue the
conversation in `camel_chat` with `/input <file>`.

### `camel_running`

The `camel_running` executable is a utility script that displays information
about running models in a formatted table. It queries the engine's `/running`
endpoint (llama-swap) and presents currently loaded models with:

* Model name and ID
* Configured TTL (seconds, humanized)
* Description from the llama-swap YAML config

#### Usage

```bash
Usage: camel_running [OPTIONS]

  -f FORMAT      output format: json, yaml, or table (default)
  -i INTERVAL    output the running table every INTERVAL seconds
  -h             this help
```

#### Environment Variables

* `CAMEL_URL`: The engine base URL.

Example usage:

```bash
camel_running -f json
camel_running -f yaml
CAMEL_URL=http://localhost:9292 camel_running
```

#### Example Output

The default `table` format renders a live view of loaded models:

```bash
$ camel_running
╭───────────────────────────┬────────────────────┬─────┬────────────────────────────────────────────────────╮
│ NAME                      │ ID                 │ TTL │ DESCRIPTION                                        │
╞═══════════════════════════╪════════════════════╪═════╪════════════════════════════════════════════════════╡
│ Qwen3-Embedding-0.6B Q8_0 │ qwen3-embedding-q8 │ 30m │ 0.6B embeddings, 1024-dim, Q8_0 quant              │
├───────────────────────────┼────────────────────┼─────┼────────────────────────────────────────────────────┤
│ Unsloth Qwen3.5-4B Q4_K_M │ qwen3.5-4b-q4      │ 30m │ 4B fast multimodal responder, 32K ctx, no thinking │
╰───────────────────────────┴────────────────────┴─────┴────────────────────────────────────────────────────╯
```

## Download

The homepage of this library is located at

* https://github.com/flori/camel

## Author

**Camel** was written by [Florian Frank](mailto:flori@ping.de)

## License

This software is licensed under the [MIT License](./LICENSE).

---

This is the end.
