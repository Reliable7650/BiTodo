# Contributing

Thanks for your interest in BiTodo.

## Development Setup

1. Install Xcode 16.4 or later.
2. Clone the repository.
3. Open `BiTodo.xcodeproj`.
4. Build and run the `BiTodo` scheme.

## Guidelines

- Keep the app small and menu-bar focused.
- Prefer simple SwiftUI/AppKit code over new dependencies.
- Avoid network features, analytics, and account systems.
- Preserve the local Markdown task file format unless a migration is clearly needed.
- Test changes with a local `xcodebuild` build before opening a pull request.

## Pull Requests

Please include:

- What changed.
- Why it changed.
- How you tested it.

Useful validation command:

```bash
xcodebuild \
  -project BiTodo.xcodeproj \
  -scheme BiTodo \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  build
```
