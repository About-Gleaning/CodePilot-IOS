# Repository Guidelines

## Project Structure & Module Organization

CodePilot is a native SwiftUI iOS app backed by `CodePilot.xcodeproj` and the shared `CodePilot` scheme. Source files live under `CodePilot/`:

- `CodePilot/App/`: app entry point and shared application state.
- `CodePilot/Views/`: SwiftUI screens and reusable view components.
- `CodePilot/Models/`: Codable API and UI data models.
- `CodePilot/Networking/`: HTTP and server-sent events clients.
- `CodePilot/Resources/`: app resources such as `Info.plist`.

There is no test target yet. Add future unit or UI tests in dedicated Xcode test targets such as `CodePilotTests/` or `CodePilotUITests/`.

## Build, Test, and Development Commands

Open the project locally:

```bash
open CodePilot.xcodeproj
```

Build from the command line:

```bash
xcodebuild -project CodePilot.xcodeproj -scheme CodePilot -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Run tests after adding a test target:

```bash
xcodebuild -project CodePilot.xcodeproj -scheme CodePilot -destination 'platform=iOS Simulator,name=iPhone 16' test
```

For manual smoke testing, start the backend described in `README.md`, launch the app, verify `/api/config` loads, send a prompt, and confirm SSE output streams into Chat.

When implementing requested features, do not proactively build, package, or launch the project after code changes. Report the completed changes and leave build, packaging, and real-device validation to the user.

## Coding Style & Naming Conventions

Use Swift 5 conventions with 2-space indentation, as in the existing files. Prefer small SwiftUI views and keep state mutation inside `AppStore` or focused model types. Name types in `UpperCamelCase`, functions and properties in `lowerCamelCase`, and API DTOs with clear response/input suffixes such as `ConfigResponse` or `GatewayInput`. Avoid broad abstractions unless multiple call sites already need them.

## Testing Guidelines

When changing networking or state transitions, add focused tests for decoding, request construction, and stream/event handling. Name tests by behavior, for example `testSendPromptRestoresPromptWhenRequestFails`. Keep tests deterministic by injecting `URLSession` or lightweight fakes instead of calling the live backend.

## Commit & Pull Request Guidelines

Git history currently only contains `first commit`, so use concise imperative commit messages going forward, for example `Add session history refresh`. Keep each commit scoped to one change.

Pull requests should include a short summary, validation steps, linked issue when available, and screenshots or screen recordings for UI changes. Note backend assumptions, simulator/device used, and any untested paths.

## Security & Configuration Tips

Do not commit local backend URLs, credentials, tokens, or generated user data. Treat server responses as untrusted: preserve decoding checks, HTTP status validation, and user-visible error messages without exposing sensitive details.
