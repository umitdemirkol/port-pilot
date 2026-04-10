import Foundation

struct ProcessManager {
    enum KillResult {
        case success
        case failed(String)
        case notFound
    }

    func terminate(pid: Int32) -> KillResult {
        let result = kill(pid, SIGTERM)
        if result == 0 { return .success }
        if errno == ESRCH { return .notFound }
        return .failed(String(cString: strerror(errno)))
    }

    func forceKill(pid: Int32) -> KillResult {
        let result = kill(pid, SIGKILL)
        if result == 0 { return .success }
        if errno == ESRCH { return .notFound }
        return .failed(String(cString: strerror(errno)))
    }

    func terminateWithFallback(pid: Int32, forceAfter: TimeInterval = 3.0) -> KillResult {
        let termResult = terminate(pid: pid)
        guard case .success = termResult else { return termResult }

        DispatchQueue.global().asyncAfter(deadline: .now() + forceAfter) { [self] in
            if isProcessRunning(pid: pid) {
                _ = forceKill(pid: pid)
            }
        }
        return .success
    }

    func isProcessRunning(pid: Int32) -> Bool {
        kill(pid, 0) == 0
    }
}
