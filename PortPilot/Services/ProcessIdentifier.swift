import Foundation

struct ProcessIdentifier {
    func identify(command: String, fullCommand: String) -> DevServerType {
        let cmd = command.lowercased()
        let full = fullCommand.lowercased()

        // --- Java / JVM: check FIRST to avoid false positives (e.g. "spring-expression" matching "express") ---
        if cmd == "java" || full.contains("/java ") {
            if full.contains("springframework") || full.contains("spring-boot") || full.contains("bootrun") {
                return .spring
            }
            return .java
        }

        // --- JavaScript frameworks (order matters: specific before generic) ---
        if full.contains("next") && (full.contains("dev") || full.contains("start")) {
            return .nextjs
        }
        if full.contains("nuxt") {
            return .nuxt
        }
        if full.contains("vite") || full.contains("vitest") {
            return .vite
        }
        if full.contains("webpack") || full.contains("webpack-dev-server") {
            return .webpack
        }
        if full.contains("react-scripts") {
            return .cra
        }
        if full.contains("ng serve") || full.contains("@angular") {
            return .angular
        }

        // --- Python frameworks ---
        if full.contains("manage.py") && full.contains("runserver") {
            return .django
        }
        if full.contains("flask") || full.contains("FLASK_APP") {
            return .flask
        }
        if full.contains("uvicorn") || full.contains("fastapi") {
            return .fastapi
        }

        // --- Ruby ---
        if full.contains("rails") || full.contains("puma") {
            return .rails
        }

        // --- Node.js frameworks (use word boundaries to avoid false positives) ---
        if matchesWord(full, "express") || full.contains("nodemon") {
            return .express
        }

        // --- Other JS runtimes ---
        if full.contains("deno") {
            return .deno
        }
        if cmd == "bun" || full.contains("/bun ") {
            return .bun
        }

        // --- Databases & infra ---
        if cmd == "postgres" || cmd == "postmaster" || full.contains("postgresql") {
            return .postgres
        }
        if cmd == "mysqld" || full.contains("mysql") {
            return .mysql
        }
        if cmd == "redis-server" || full.contains("redis") {
            return .redis
        }
        if cmd == "mongod" || full.contains("mongodb") {
            return .mongo
        }
        if full.contains("docker") || full.contains("com.docker") {
            return .docker
        }

        // --- Generic runtimes (last resort) ---
        if cmd == "node" || full.contains("/node ") {
            return .node
        }
        if cmd == "php" || full.contains("php -S") || full.contains("artisan serve") {
            return .php
        }
        if cmd == "python" || cmd == "python3" || full.contains("python") {
            return .python
        }
        if cmd == "ruby" || full.contains("ruby") {
            return .ruby
        }
        if full.contains("cargo") || cmd.hasSuffix("-rs") {
            return .rust
        }
        if full.contains("dotnet") {
            return .dotnet
        }
        if cmd == "main" || full.contains("go-build") || full.contains("go run") {
            return .goServer
        }
        if full.contains("gradle") && full.contains("boot") {
            return .spring
        }

        return .unknown
    }

    /// Match a whole word to avoid substring false positives like "expression" matching "express"
    private func matchesWord(_ text: String, _ word: String) -> Bool {
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: word))\\b"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    // MARK: - Project Name Extraction

    func extractProjectName(pid: Int32, fullCommand: String, serverType: DevServerType) -> String? {
        if let cwdName = projectNameFromWorkingDirectory(pid: pid) {
            return cwdName
        }

        if serverType == .spring || serverType == .java {
            if let name = projectNameFromJavaClasspath(fullCommand) {
                return name
            }
        }

        if let name = projectNameFromJarFile(fullCommand) {
            return name
        }

        return nil
    }

    private func projectNameFromWorkingDirectory(pid: Int32) -> String? {
        let result = ShellCommand.run("/usr/sbin/lsof -p \(pid) -d cwd -Fn 2>/dev/null")
        let lines = result.output.components(separatedBy: "\n")
        guard let cwdLine = lines.first(where: { $0.hasPrefix("n") && !$0.contains("(") }) else {
            return nil
        }
        let cwd = String(cwdLine.dropFirst())
        let name = (cwd as NSString).lastPathComponent

        let ignoredDirs: Set<String> = ["Desktop", "Documents", "Downloads", "Home", "/", "Users", "tmp", "var"]
        if ignoredDirs.contains(name) { return nil }

        return name
    }

    private func projectNameFromJavaClasspath(_ fullCommand: String) -> String? {
        guard let cpRange = fullCommand.range(of: "-classpath ") ?? fullCommand.range(of: "-cp ") else {
            return nil
        }
        let afterCp = String(fullCommand[cpRange.upperBound...])
        let firstEntry = afterCp.components(separatedBy: ":").first ?? afterCp

        if firstEntry.contains("/target/classes") {
            let path = firstEntry.replacingOccurrences(of: "/target/classes", with: "")
            return (path as NSString).lastPathComponent
        }
        if firstEntry.contains("/build/classes") {
            let parts = firstEntry.components(separatedBy: "/build/classes")
            if let base = parts.first {
                return (base as NSString).lastPathComponent
            }
        }
        return nil
    }

    private func projectNameFromJarFile(_ fullCommand: String) -> String? {
        guard let jarRange = fullCommand.range(of: "-jar ") else { return nil }
        let afterJar = String(fullCommand[jarRange.upperBound...])
        let jarPath = afterJar.components(separatedBy: " ").first ?? afterJar
        var name = (jarPath as NSString).lastPathComponent
        // Strip version suffix: my-app-1.0.0.jar → my-app
        if let dotJar = name.range(of: "-\\d+\\.\\d+", options: .regularExpression) {
            name = String(name[name.startIndex..<dotJar.lowerBound])
        } else {
            name = name.replacingOccurrences(of: ".jar", with: "")
        }
        return name.isEmpty ? nil : name
    }
}
