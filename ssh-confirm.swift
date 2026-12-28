// SSH_ASKPASS helper: asks for Touch ID (or the login password) before
// ssh-agent uses a key that was added with the "confirm" constraint.
//
// ssh-agent signs if we exit 0 and print "yes" OR NOTHING, so every refusal
// prints "no" and exits 1.
import Foundation
import LocalAuthentication

func finish(_ approved: Bool) -> Never {
    print(approved ? "yes" : "no")
    exit(approved ? 0 : 1)
}

// ssh-agent's prompt: "Allow use of key <comment>?\nKey fingerprint SHA256:..."
// macOS shows it as: "ssh-confirm" is trying to <reason>.
let prompt = CommandLine.arguments.dropFirst().joined(separator: " ")
let reason = prompt.isEmpty
    ? "use an SSH key"
    : prompt.replacingOccurrences(of: "Allow use of key", with: "use SSH key")

LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
    finish(success)
}

// ssh-agent handles one request at a time, so don't block it forever.
sleep(30)
finish(false)
