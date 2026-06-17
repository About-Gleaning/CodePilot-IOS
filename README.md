# CodePilot iOS

Native SwiftUI client for the existing CodePilot backend.

## Current scope

- Loads `/api/config`, `/api/session/status`, `/api/session/replay`, and `/api/sessions`.
- Sends user tasks through `POST /api/session/input` using the existing `GatewayInput` shape.
- Receives server-sent events from `/api/session/stream?after_seq=...`.
- Displays user messages, assistant completed messages, live `llm_delta`, live `llm_reasoning_delta`, tool parts, event history, and session history.
- Does not modify the backend API.

## Local backend

Start the existing backend from the sibling `CodePilot` repository:

```bash
cd /Users/duwen/workspace/github/code-liurui/CodePilot/backend
uv run uvicorn codepilot.main:app --app-dir src --reload --host 0.0.0.0 --port 8000
```

The app defaults to a simulator-friendly URL:

```text
http://127.0.0.1:8000
```

When running on a physical iPhone, `127.0.0.1` and `localhost` point to the iPhone itself, not the Mac. Keep the backend listening on `0.0.0.0`, then set the app's Settings tab to the Mac Wi-Fi address:

```text
http://<Mac Wi-Fi IP>:8000
```

Find the Mac Wi-Fi IP with:

```bash
ipconfig getifaddr en0
```

Before testing in the app, verify the same URL works from iPhone Safari:

```text
http://<Mac Wi-Fi IP>:8000/api/config
```

If Safari cannot load it, check that the iPhone and Mac are on the same Wi-Fi, the Wi-Fi does not isolate client devices, and macOS Firewall allows the Python/uvicorn backend to receive incoming connections.

## Build iOS Apps verification

The project is:

```text
/Users/duwen/workspace/github/code-liurui/codepilot-ios/CodePilot.xcodeproj
```

The scheme is:

```text
CodePilot
```

The current machine only has Command Line Tools selected:

```text
/Library/Developer/CommandLineTools
```

Build iOS Apps cannot launch the simulator until a full Xcode installation is available and selected. The plugin currently fails with:

```text
unable to find utility "xcodebuild", not a developer tool or in PATH
unable to find utility "simctl", not a developer tool or in PATH
```

After installing/selecting Xcode, verify with Build iOS Apps:

1. `discover_projs`
2. `session_set_defaults` for project `CodePilot.xcodeproj`, scheme `CodePilot`
3. `build_run_sim`
4. `snapshot_ui`

## Acceptance smoke test

1. Start the backend.
2. Launch the iOS app.
3. Confirm Chat shows provider/model/agent options from `/api/config`.
4. Send a prompt.
5. Confirm the user message appears.
6. Confirm live assistant output appears from SSE.
7. Confirm the completed assistant message replaces the live output.
