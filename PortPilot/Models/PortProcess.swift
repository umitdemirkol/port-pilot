import SwiftUI

struct PortProcess: Identifiable, Hashable {
    var id: String { "\(pid):\(port)" }
    let pid: Int32
    let port: UInt16
    let command: String
    let fullCommand: String
    let serverType: DevServerType
    let address: String
    let user: String
    let projectName: String?

    var isSystemPort: Bool { port < 1024 }

    var displayName: String {
        if let project = projectName {
            return project
        }
        if serverType != .unknown {
            return serverType.rawValue
        }
        return command.isEmpty ? "Unknown" : command
    }

    var subtitle: String {
        if projectName != nil && serverType != .unknown {
            return serverType.rawValue
        }
        return command
    }

    var browserURL: URL? {
        let host = (address == "*" || address == "0.0.0.0") ? "localhost" : address
        return URL(string: "http://\(host):\(port)")
    }
}

enum DevServerType: String, CaseIterable {
    case nextjs = "Next.js"
    case nuxt = "Nuxt"
    case vite = "Vite"
    case webpack = "Webpack"
    case cra = "Create React App"
    case angular = "Angular"
    case django = "Django"
    case flask = "Flask"
    case fastapi = "FastAPI"
    case rails = "Rails"
    case express = "Express"
    case node = "Node.js"
    case deno = "Deno"
    case bun = "Bun"
    case php = "PHP"
    case goServer = "Go"
    case python = "Python"
    case ruby = "Ruby"
    case rust = "Rust"
    case java = "Java"
    case spring = "Spring Boot"
    case dotnet = ".NET"
    case postgres = "PostgreSQL"
    case mysql = "MySQL"
    case redis = "Redis"
    case mongo = "MongoDB"
    case docker = "Docker"
    case unknown = "Unknown"

    var iconName: String {
        switch self {
        case .nextjs, .nuxt, .vite, .webpack, .cra, .angular:
            return "globe"
        case .django, .flask, .fastapi, .rails, .express, .spring:
            return "server.rack"
        case .node, .deno, .bun:
            return "terminal"
        case .php:
            return "chevron.left.forwardslash.chevron.right"
        case .goServer, .rust, .java, .dotnet:
            return "cpu"
        case .python, .ruby:
            return "ladybug"
        case .postgres, .mysql, .mongo:
            return "cylinder"
        case .redis:
            return "memorychip"
        case .docker:
            return "shippingbox"
        case .unknown:
            return "network"
        }
    }

    var color: Color {
        switch self {
        case .nextjs:       return .primary
        case .nuxt:         return .green
        case .vite:         return .purple
        case .webpack:       return .blue
        case .cra:          return .cyan
        case .angular:      return .red
        case .django:       return .green
        case .flask:        return .gray
        case .fastapi:      return .teal
        case .rails:        return .red
        case .express:      return .yellow
        case .node:         return .green
        case .deno:         return .primary
        case .bun:          return .orange
        case .php:          return .indigo
        case .goServer:     return .cyan
        case .python:       return .yellow
        case .ruby:         return .red
        case .rust:         return .orange
        case .java:         return .red
        case .spring:       return .green
        case .dotnet:       return .purple
        case .postgres:     return .blue
        case .mysql:        return .orange
        case .redis:        return .red
        case .mongo:        return .green
        case .docker:       return .blue
        case .unknown:      return .secondary
        }
    }
}
