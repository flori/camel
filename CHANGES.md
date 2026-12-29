# Changes

## 2026-12-30 v0.2.0

### Features
- Exposed `n_ctx` and `n_prompt_tokens` attributes on
  `Camel::Errors::ContextSizeExceededError`. These fields are populated from
  the engine's error response when available and default to `nil` for backward
  compatibility.

### Improvements
- Updated `Camel::Client#request` to explicitly pass `n_ctx` and
  `n_prompt_tokens` when raising `Camel::Errors::ContextSizeExceededError`.
- Refined the error raising mechanism to use explicit `.new` instantiation to
  correctly handle keyword arguments and avoid backtrace interpretation issues.

### Testing
- Added test cases for `Camel::Errors::ContextSizeExceededError` to verify that
  `n_ctx` and `n_prompt_tokens` are correctly extracted when present in the
  engine response.
- Added test cases to confirm that `n_ctx` and `n_prompt_tokens` default to
  `nil` when the engine omits these fields.

## 2026-12-29 v0.1.0

### Features
- Added `tool_call_id` attribute to `Camel::Message` to store the ID of the
  tool call a message responds to.
- `Camel::MessageEncoder#perform` now emits `tool_call_id` and `name` keys for
  messages with `role: 'tool'`.
- `Camel::MessageEncoder#perform` now normalizes `tool_calls` entries by
  injecting `type: 'function'` if not already present, ensuring the full OpenAI
  wire shape (`id`, `type`, `function.name`, `function.arguments`) is produced.

### Improvements
- `Camel::MessageEncoder#perform` now dups each tool call hash before
  modification to avoid mutating the original `Message` storage.

### Build & CI
- Added `ruby:4.1-alpine` to the test matrix in `.all_images.yml`.
- Updated `gem_hadar` development dependency to **3.0.3** in `camel.gemspec`.

### Testing
- Added specs for `tool_call_id` storage, `as_json` inclusion, and JSON
  round-tripping in `Camel::Message`.
- Added specs for `Camel::MessageEncoder` to verify emission of `tool_call_id`
  and `name` for tool-role messages and omission for non-tool messages.
- Added specs to verify that `tool_calls` are normalized with `type:
  'function'` and that existing `type` keys are preserved.

## 2026-12-27 v0.0.0

- Start
