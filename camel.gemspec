# -*- encoding: utf-8 -*-
# stub: camel 0.0.0 ruby lib

Gem::Specification.new do |s|
  s.name = "camel".freeze
  s.version = "0.0.0".freeze

  s.required_rubygems_version = Gem::Requirement.new(">= 0".freeze) if s.respond_to? :required_rubygems_version=
  s.require_paths = ["lib".freeze]
  s.authors = ["Florian Frank".freeze]
  s.date = "1980-01-02"
  s.description = "Ruby client library for any OpenAI-compatible inference engine -\nllama.cpp, llama-swap, vLLM, LM Studio, or a remote OpenAI endpoint.\nSpeaks the OpenAI wire protocol and normalizes responses into a\nsingle flat shape for handlers and downstream consumers.\n".freeze
  s.email = "flori@ping.de".freeze
  s.executables = ["camel_console".freeze, "camel_cli".freeze, "camel_running".freeze]
  s.extra_rdoc_files = ["README.md".freeze, "lib/camel.rb".freeze, "lib/camel/base_url.rb".freeze, "lib/camel/body_mapper.rb".freeze, "lib/camel/client.rb".freeze, "lib/camel/client/command.rb".freeze, "lib/camel/client/configuration/config.rb".freeze, "lib/camel/client/doc.rb".freeze, "lib/camel/commands/chat.rb".freeze, "lib/camel/commands/embeddings.rb".freeze, "lib/camel/commands/generate.rb".freeze, "lib/camel/commands/models.rb".freeze, "lib/camel/commands/running.rb".freeze, "lib/camel/commands/show.rb".freeze, "lib/camel/commands/version.rb".freeze, "lib/camel/dto.rb".freeze, "lib/camel/errors.rb".freeze, "lib/camel/handlers.rb".freeze, "lib/camel/handlers/collector.rb".freeze, "lib/camel/handlers/concern.rb".freeze, "lib/camel/handlers/dump_json.rb".freeze, "lib/camel/handlers/dump_yaml.rb".freeze, "lib/camel/handlers/markdown.rb".freeze, "lib/camel/handlers/nop.rb".freeze, "lib/camel/handlers/print.rb".freeze, "lib/camel/handlers/say.rb".freeze, "lib/camel/handlers/single.rb".freeze, "lib/camel/image.rb".freeze, "lib/camel/json_loader.rb".freeze, "lib/camel/message.rb".freeze, "lib/camel/message_encoder.rb".freeze, "lib/camel/options.rb".freeze, "lib/camel/response.rb".freeze, "lib/camel/tool.rb".freeze, "lib/camel/tool/function.rb".freeze, "lib/camel/tool/function/parameters.rb".freeze, "lib/camel/tool/function/parameters/property.rb".freeze, "lib/camel/version.rb".freeze]
  s.files = [".envrc".freeze, ".utilsrc".freeze, "CHANGES.md".freeze, "Gemfile".freeze, "LICENSE".freeze, "README.md".freeze, "Rakefile".freeze, "bin/camel_cli".freeze, "bin/camel_console".freeze, "bin/camel_running".freeze, "camel.gemspec".freeze, "lib/camel.rb".freeze, "lib/camel/base_url.rb".freeze, "lib/camel/body_mapper.rb".freeze, "lib/camel/client.rb".freeze, "lib/camel/client/command.rb".freeze, "lib/camel/client/configuration/config.rb".freeze, "lib/camel/client/doc.rb".freeze, "lib/camel/commands/chat.rb".freeze, "lib/camel/commands/embeddings.rb".freeze, "lib/camel/commands/generate.rb".freeze, "lib/camel/commands/models.rb".freeze, "lib/camel/commands/running.rb".freeze, "lib/camel/commands/show.rb".freeze, "lib/camel/commands/version.rb".freeze, "lib/camel/dto.rb".freeze, "lib/camel/errors.rb".freeze, "lib/camel/handlers.rb".freeze, "lib/camel/handlers/collector.rb".freeze, "lib/camel/handlers/concern.rb".freeze, "lib/camel/handlers/dump_json.rb".freeze, "lib/camel/handlers/dump_yaml.rb".freeze, "lib/camel/handlers/markdown.rb".freeze, "lib/camel/handlers/nop.rb".freeze, "lib/camel/handlers/print.rb".freeze, "lib/camel/handlers/say.rb".freeze, "lib/camel/handlers/single.rb".freeze, "lib/camel/image.rb".freeze, "lib/camel/json_loader.rb".freeze, "lib/camel/message.rb".freeze, "lib/camel/message_encoder.rb".freeze, "lib/camel/options.rb".freeze, "lib/camel/response.rb".freeze, "lib/camel/tool.rb".freeze, "lib/camel/tool/function.rb".freeze, "lib/camel/tool/function/parameters.rb".freeze, "lib/camel/tool/function/parameters/property.rb".freeze, "lib/camel/version.rb".freeze, "spec/assets/client.json".freeze, "spec/assets/kitten.jpg".freeze, "spec/assets/options.json".freeze, "spec/assets/sse_chat_stream.txt".freeze, "spec/camel/base_url_spec.rb".freeze, "spec/camel/client/doc_spec.rb".freeze, "spec/camel/client_spec.rb".freeze, "spec/camel/client_sse_spec.rb".freeze, "spec/camel/commands/chat_spec.rb".freeze, "spec/camel/commands/embeddings_spec.rb".freeze, "spec/camel/commands/generate_spec.rb".freeze, "spec/camel/commands/models_spec.rb".freeze, "spec/camel/commands/running_spec.rb".freeze, "spec/camel/commands/show_spec.rb".freeze, "spec/camel/commands/version_spec.rb".freeze, "spec/camel/dto_spec.rb".freeze, "spec/camel/handlers/collector_spec.rb".freeze, "spec/camel/handlers/dump_json_spec.rb".freeze, "spec/camel/handlers/dump_yaml_spec.rb".freeze, "spec/camel/handlers/markdown_spec.rb".freeze, "spec/camel/handlers/nop_spec.rb".freeze, "spec/camel/handlers/print_spec.rb".freeze, "spec/camel/handlers/say_spec.rb".freeze, "spec/camel/handlers/single_spec.rb".freeze, "spec/camel/image_spec.rb".freeze, "spec/camel/message_encoder_spec.rb".freeze, "spec/camel/message_spec.rb".freeze, "spec/camel/options_spec.rb".freeze, "spec/camel/response_spec.rb".freeze, "spec/camel/tool_spec.rb".freeze, "spec/spec_helper.rb".freeze]
  s.homepage = "https://github.com/flori/camel".freeze
  s.licenses = ["MIT".freeze]
  s.rdoc_options = ["--title".freeze, "Camel - Ruby client for OpenAI-compatible LLM engines (llama.cpp, llama-swap, vLLM)".freeze, "--main".freeze, "README.md".freeze]
  s.required_ruby_version = Gem::Requirement.new(">= 3.2".freeze)
  s.rubygems_version = "4.1.4".freeze
  s.summary = "Ruby client for OpenAI-compatible LLM engines (llama.cpp, llama-swap, vLLM)".freeze

  s.specification_version = 4

  s.add_development_dependency("gem_hadar".freeze, [">= 2.28.1".freeze])
  s.add_development_dependency("all_images".freeze, ["~> 0.12".freeze])
  s.add_development_dependency("rspec".freeze, ["~> 3.2".freeze])
  s.add_development_dependency("kramdown".freeze, ["~> 2.0".freeze])
  s.add_development_dependency("webmock".freeze, [">= 0".freeze])
  s.add_development_dependency("debug".freeze, [">= 0".freeze])
  s.add_development_dependency("simplecov".freeze, [">= 0".freeze])
  s.add_development_dependency("context_spook".freeze, [">= 0".freeze])
  s.add_runtime_dependency("excon".freeze, ["~> 1.0".freeze])
  s.add_runtime_dependency("json".freeze, [">= 2.0".freeze, "< 4".freeze])
  s.add_runtime_dependency("json-generic_object".freeze, [">= 0".freeze])
  s.add_runtime_dependency("tins".freeze, ["~> 1.63".freeze])
  s.add_runtime_dependency("term-ansicolor".freeze, ["~> 1.11".freeze])
  s.add_runtime_dependency("kramdown-ansi".freeze, ["~> 0.0".freeze, ">= 0.0.1".freeze])
  s.add_runtime_dependency("ostruct".freeze, ["~> 0.0".freeze])
  s.add_runtime_dependency("terminal-table".freeze, [">= 3.0".freeze])
  s.add_runtime_dependency("nokogiri".freeze, ["~> 1.0".freeze])
  s.add_runtime_dependency("mime-types".freeze, ["~> 3.0".freeze])
end
