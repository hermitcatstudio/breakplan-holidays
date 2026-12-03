#!/usr/bin/env swift
// Rebuilds site/es-ct-town-holidays.json, Catalonia's towns' local holidays, from a downloaded copy of the dataset.
// Usage: swift scripts/build-town-data.swift <rows.json> <metadata.json> <published file>
// The workflow downloads the first two (.github/workflows/publish.yml). This script never goes to the network.
//
// Source: Generalitat de Catalunya, "Calendari de festes locals a Catalunya" (dataset b4eh-r8up on
// analisi.transparenciacatalunya.cat). One row per town and day. What the script keeps:
// - Only rows whose `festiu` is "Festiu local". The dataset also carries national days per town, and for 2025
//   about 9,000 "Festa local" rows that are not local holidays.
// - Only ids of the form 08|17|25|43 + 6 digits (province, INE municipality, pedania); a few rows are tests.
// - Each date once per town and year.
// - Every year from the first one already published. A new year is added by itself once the source has it.
//
// It exits with an error, and leaves the published file as it was, when the data doesn't parse, a town has more
// than 2 local days in a year, fewer than 940 municipalities come out, or a published year would disappear or
// lose more than 5% of its towns or days. A new year with far fewer towns than the last one is held back with a
// warning: the app reads a year in the file as complete.
// When the days are the same as the published ones, the file isn't touched.

import Foundation

func fail(_ message: String) -> Never {
    print("::error::\(message)")
    exit(1)
}

func readJSON(_ path: String) -> Any {
    guard let data = FileManager.default.contents(atPath: path) else { fail("can't read \(path)") }
    guard let object = try? JSONSerialization.jsonObject(with: data) else { fail("\(path) isn't JSON") }
    return object
}

typealias Years = [String: [String: [String]]]

let arguments = CommandLine.arguments
guard arguments.count == 4 else { fail("usage: build-town-data.swift <rows.json> <metadata.json> <published file>") }
let publishedPath = arguments[3]

guard let rows = readJSON(arguments[1]) as? [[String: Any]] else { fail("the dataset isn't a JSON array of rows") }
guard let metadata = readJSON(arguments[2]) as? [String: Any], let updatedAt = metadata["rowsUpdatedAt"] as? Double else {
    fail("the metadata has no rowsUpdatedAt")
}
guard var file = readJSON(publishedPath) as? [String: Any], let published = file["years"] as? Years,
      let firstYear = published.keys.min(), let lastYear = published.keys.max()
else { fail("\(publishedPath) has no years") }

let validID = #/(08|17|25|43)\d{6}/#
let validYear = #/20\d\d/#
var municipalities = Set<Substring>()
var days: [String: [String: Set<String>]] = [:]
for row in rows {
    guard let id = row["codi_municipal"] as? String, id.wholeMatch(of: validID) != nil,
          let year = row["any_calendari"] as? String, year.wholeMatch(of: validYear) != nil
    else { continue }
    municipalities.insert(id.prefix(5))
    guard year >= firstYear, row["festiu"] as? String == "Festiu local", let date = row["data"] as? String else { continue }
    let day = String(date.prefix(10))
    guard day.hasPrefix(year + "-"), day.wholeMatch(of: #/\d{4}-\d\d-\d\d/#) != nil else {
        fail("\(id) has a bad day for \(year): \(day)")
    }
    days[year, default: [:]][id, default: []].insert(day)
}

guard municipalities.count >= 940 else { fail("only \(municipalities.count) municipalities") }

var years: Years = [:]
for (year, towns) in days {
    for (id, dates) in towns where dates.count > 2 {
        fail("\(id) has \(dates.count) local days in \(year): \(dates.sorted())")
    }
    if published[year] == nil, towns.count * 10 < (published[lastYear] ?? [:]).count * 9 {
        print("::warning::\(year) is held back: only \(towns.count) towns so far")
        continue
    }
    years[year] = towns.mapValues { $0.sorted() }
    print("\(year): \(towns.count) towns")
}

func dayCount(_ towns: [String: [String]]) -> Int { towns.values.reduce(0) { $0 + $1.count } }

for (year, old) in published {
    guard let new = years[year] else { fail("\(year) is published but no longer in the dataset") }
    let lost = old.keys.filter { new[$0] == nil }.count
    if lost * 20 > old.count { fail("\(year) would lose \(lost) of \(old.count) towns") }
    if dayCount(new) * 20 < dayCount(old) * 19 { fail("\(year) would go from \(dayCount(old)) days to \(dayCount(new))") }
}

if years == published {
    print("no change")
    exit(0)
}

let dayFormat = DateFormatter()
dayFormat.locale = Locale(identifier: "en_US_POSIX")
dayFormat.timeZone = TimeZone(identifier: "Europe/Madrid")
dayFormat.dateFormat = "yyyy-MM-dd"
file["updated"] = dayFormat.string(from: Date(timeIntervalSince1970: updatedAt))
file["years"] = years
do {
    let data = try JSONSerialization.data(withJSONObject: file, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    try (data + Data("\n".utf8)).write(to: URL(fileURLWithPath: publishedPath), options: .atomic)
    print("wrote \(publishedPath)")
} catch {
    fail("can't write \(publishedPath): \(error)")
}
