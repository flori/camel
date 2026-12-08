require 'gem_hadar'

GemHadar do
  name        'camel'
  module_type :module
  author      'Florian Frank'
  email       'flori@ping.de'
  homepage    "https://github.com/flori/#{name}"
  summary     'Ruby client for OpenAI-compatible LLM engines (llama.cpp, llama-swap, vLLM)'
  description <<~EOT
    Ruby client library for any OpenAI-compatible inference engine -
    llama.cpp, llama-swap, vLLM, LM Studio, or a remote OpenAI endpoint.
    Speaks the OpenAI wire protocol and normalizes responses into a
    single flat shape for handlers and downstream consumers.
  EOT
  spec_dir    'spec'
  ignore      '.*.sw[pon]', 'pkg', 'Gemfile.lock', '.AppleDouble', '.bundle',
    '.yardoc', 'doc', 'tags', 'errors.lst', 'cscope.out', 'coverage', 'tmp'
  package_ignore '.all_images.yml', '.tool-versions', '.gitignore', 'VERSION',
    '.rspec', '.github', '.contexts', '.yardopts'
  readme      'README.md'

  executables << 'camel_console' << 'camel_cli' << 'camel_running'

  changelog do
    filename 'CHANGES.md'
  end

  github_workflows(
    'static.yml' => {}
  )

  required_ruby_version  '>= 3.2'

  dependency             'excon',                 '~> 1.0'
  dependency             'json',                  '>= 2.0', '< 4'
  dependency             'json-generic_object'
  dependency             'tins',                  '~> 1.63'
  dependency             'term-ansicolor',        '~> 1.11'
  dependency             'kramdown-ansi',         '~> 0.0', '>= 0.0.1'
  dependency             'ostruct',               '~> 0.0'
  dependency             'terminal-table',        '>= 3.0'
  dependency             'nokogiri',              '~> 1.0'
  dependency             'mime-types',            '~> 3.0'
  development_dependency 'all_images',            '~> 0.12'
  development_dependency 'rspec',                 '~> 3.2'
  development_dependency 'kramdown',              '~> 2.0'
  development_dependency 'webmock'
  development_dependency 'debug'
  development_dependency 'simplecov'
  development_dependency 'context_spook'

  licenses << 'MIT'

  clobber 'coverage'
end
