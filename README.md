# PortPilot

A native macOS menu bar app that monitors active localhost ports, identifies development servers, and lets you kill processes with one click.

## Features

- **Menu Bar App** — Lives in the menu bar, stays out of your way
- **Auto-Detection** — Recognizes 25+ dev server types: Next.js, Vite, Nuxt, Django, Flask, FastAPI, Spring Boot, Express, Rails, Go, Rust, and more
- **Project Names** — Shows the actual project name (extracted from working directory or classpath)
- **Live Updates** — Menu refreshes automatically while open, even when new servers start
- **One-Click Kill** — Terminate any process directly from the dropdown (SIGTERM with SIGKILL fallback)
- **Detail Window** — Full searchable/filterable list with process info, port, PID, and full command
- **Configurable** — Scan interval (1s–10s), show/hide system ports, launch at login

## Supported Dev Servers


| Category | Frameworks                                                |
| -------- | --------------------------------------------------------- |
| Frontend | Next.js, Nuxt, Vite, Webpack, Create React App, Angular   |
| Backend  | Django, Flask, FastAPI, Rails, Express, Spring Boot, .NET |
| Runtime  | Node.js, Deno, Bun, Go, Rust, Python, Ruby, PHP, Java     |
| Database | PostgreSQL, MySQL, Redis, MongoDB                         |
| Infra    | Docker                                                    |


## Installation

### Download

1. Go to [Releases](../../releases)
2. Download `PortPilot-x.x.x-mac.zip`
3. Unzip and drag `PortPilot.app` to `/Applications`
4. First launch: Right-click the app > **Open** (required once for unsigned apps)

### Build from Source

```bash
git clone https://github.com/umitugurdemirkol/PortPilot.git
cd PortPilot
xcodebuild -project PortPilot.xcodeproj -scheme PortPilot -configuration Release build
```

The built app will be in `~/Library/Developer/Xcode/DerivedData/PortPilot-*/Build/Products/Release/PortPilot.app`.

Or open `PortPilot.xcodeproj` in Xcode and press **Cmd+R**.

## Requirements

- macOS 14.0 (Sonoma) or later
- No sandbox — the app needs access to `lsof` and process signals to function

## How It Works

1. Periodically runs `lsof -iTCP -sTCP:LISTEN` to discover open TCP ports
2. Uses `ps` to get the full command line of each process
3. Identifies the dev server type by pattern-matching the command
4. Extracts the project name from the process working directory or classpath
5. Displays everything in a native NSMenu dropdown and an optional SwiftUI detail window

## License

MIT