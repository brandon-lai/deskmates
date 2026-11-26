import DeskmatesCore
import Foundation

@MainActor
func dump() {
    let m = Monitor()
    m.hideAfter = .infinity
    m.step(Date())
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try! enc.encode(m.views)
    print(String(decoding: data, as: UTF8.self))
}

let args = CommandLine.arguments
if args.count == 4, args[1] == "--replay", let p = Provider(rawValue: args[2]) {
    replay(p, args[3])
    exit(0)
}

if CommandLine.arguments.contains("--dump") {
    MainActor.assumeIsolated { dump() }
    exit(0)
}
