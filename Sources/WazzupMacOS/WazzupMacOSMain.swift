import Darwin
import Foundation
import WazzupMacOSCore

@main
enum WazzupMacOSMain {
    static func main() async {
        let fetchers = EventKitFetchers()
        let command = WazzupCommand(
            calendarFetcher: fetchers,
            reminderFetcher: fetchers,
            jsonEncoder: ItemJSONEncoder(calendar: .current)
        )
        let result = await command.run(
            arguments: Array(CommandLine.arguments.dropFirst()),
            now: Date(),
            calendar: .current
        )

        if !result.stdout.isEmpty {
            print(result.stdout, terminator: "")
        }

        if !result.stderr.isEmpty {
            FileHandle.standardError.write(Data(result.stderr.utf8))
        }

        exit(Int32(result.exitCode))
    }
}
