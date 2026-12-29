# Changes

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
