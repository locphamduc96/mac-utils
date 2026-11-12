// MIT License
// Copyright (c) 2026 MacUtils

import Foundation
import MacUtilsCore
@testable import VietTyping
import XCTest

/// Compares the engine with a reference engine (Mkey / OpenKey) on the same key sequences. Both steps are skipped
/// unless their environment variable is set:
/// 1. `MACUTILS_PARITY_DUMP=/abs/sequences.tsv swift test --filter VietParityTests/testDumpSequences`
///    writes `<method>\t<config>\t<keys>` lines for the reference harness.
/// 2. `MACUTILS_PARITY_REFERENCE=/abs/reference.tsv MACUTILS_PARITY_REPORT=/abs/report.md swift test --filter
///    VietParityTests/testCompareWithReference` types the same keys here and reports every difference.
/// Configs: "mkey" = Mkey defaults (modern tone placement, no English restore), "owner" = the owner's settings
/// (classic placement, English restore with the macOS dictionary).
final class VietParityTests: XCTestCase {
    private static let listConfigs = ["mkey", "owner"]

    /// Everyday Vietnamese, typed in the natural order (tone last).
    private static let listSentences = """
    Hôm nay trời đẹp quá, mình đi uống cà phê nhé.
    Tôi đang làm việc ở công ty phần mềm tại Hà Nội.
    Người Việt Nam rất hiếu khách và thân thiện.
    Bạn có khỏe không? Lâu rồi không gặp, nhớ bạn lắm.
    Chúng ta cần hoàn thành dự án trước thứ sáu tuần sau.
    Quyển sách này nói về lịch sử và văn hóa của người Việt.
    Thời tiết hôm qua thật khó chịu, mưa suốt cả ngày.
    Anh ấy thường xuyên luyện tập thể thao vào buổi sáng.
    Giá xăng tăng khiến nhiều gia đình phải tiết kiệm hơn.
    Những chiếc thuyền nhỏ khuya khoắt ngoài khơi xa.
    Nguyễn Trãi viết Bình Ngô đại cáo năm một nghìn bốn trăm hai mươi tám.
    Hãy kiểm tra lại mã nguồn trước khi gửi yêu cầu hợp nhất.
    Điện thoại của tôi bị hỏng màn hình, phải mang đi sửa.
    Cô giáo khuyên học sinh đọc nhiều truyện ngắn và thơ.
    Ở quê ngoại, buổi chiều thường nghe tiếng chuông chùa.
    Cửa hàng đóng cửa lúc mười giờ tối, nhớ đến sớm nhé.
    Chị ơi, cho em hỏi đường đến bệnh viện gần nhất với ạ.
    Khuôn mặt cậu bé rạng rỡ khi nhận được quà sinh nhật.
    Thuở nhỏ tôi hay theo ông nội ra đồng xem gặt lúa.
    Quốc hội thông qua luật mới về bảo vệ môi trường.
    Ngoằn ngoèo, khuếch khoác, nguệch ngoạc, huơ tay, thuở xưa, quặp, khuỷu tay.
    """.split(separator: "\n").map(String.init)

    private static func telexKeys(for text: String, method: VietInputMethod) -> String {
        var keys = ""
        var word = ""
        func flush() {
            if !word.isEmpty {
                keys += VietWord(displayed: word)?.keys(method: method) ?? word
                word = ""
            }
        }
        for character in text {
            if character.isLetter {
                word.append(character)
            } else {
                flush()
                keys.append(character)
            }
        }
        flush()
        return keys
    }

    /// Category → key sequences.
    static func sequences(method: VietInputMethod) -> [(category: String, keys: String)] {
        var result: [(String, String)] = []
        for syllable in VietTypingTestSupport.allSyllables() {
            for keys in VietTypingTestSupport.keyOrders(for: syllable, method: method) {
                result.append(("syllable", keys + " "))
            }
            let canonical = syllable.keys(method: method)
            // Capitalised and all caps: Shift reaches the engine as uppercase keys.
            result.append(("capitalised", canonical.prefix(1).uppercased() + canonical.dropFirst() + " "))
            result.append(("uppercase", canonical.uppercased() + " "))
            // Fix a typo: delete the last letter on screen and type it again.
            if let last = syllable.rendered(modernStyle: false).last, last.isASCII, canonical.count > 2 {
                result.append(("backspace", canonical + "<" + String(last) + " "))
            }
        }
        for sentence in listSentences {
            result.append(("sentence", telexKeys(for: sentence, method: method) + " "))
        }
        if method == .telex {
            for word in Set(VietEnglishRestoreTests.listWords).sorted() {
                result.append(("english", word + " "))
            }
            // Random letters: invalid and borderline words.
            var generator = SeededGenerator(seed: 2026)
            let alphabet = Array("abcdeghiklmnopqrstuvxywfjz")
            for _ in 0 ..< 20000 {
                let length = Int.random(in: 2 ... 7, using: &generator)
                let keys = String((0 ..< length).map { _ in alphabet.randomElement(using: &generator)! })
                result.append(("random", keys + " "))
            }
        }
        return result
    }

    func testDumpSequences() throws {
        guard let path = ProcessInfo.processInfo.environment["MACUTILS_PARITY_DUMP"] else {
            throw XCTSkip("MACUTILS_PARITY_DUMP not set")
        }
        var lines: [String] = []
        for method in [VietInputMethod.telex, .vni] {
            for (_, keys) in Self.sequences(method: method) {
                for config in Self.listConfigs {
                    lines.append("\(method.rawValue)\t\(config)\t\(keys)")
                }
            }
        }
        try lines.joined(separator: "\n").appending("\n").write(toFile: path, atomically: true, encoding: .utf8)
        print("Parity: wrote \(lines.count) sequences")
    }

    func testCompareWithReference() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let referencePath = environment["MACUTILS_PARITY_REFERENCE"] else {
            throw XCTSkip("MACUTILS_PARITY_REFERENCE not set")
        }
        var mapCategories: [String: String] = [:]
        for method in [VietInputMethod.telex, .vni] {
            for (category, keys) in Self.sequences(method: method) {
                mapCategories["\(method.rawValue)\t\(keys)"] = category
            }
        }

        var mapTotals: [String: Int] = [:]
        var mapDiffs: [String: [String]] = [:]
        let reference = try String(contentsOfFile: referencePath, encoding: .utf8)
        for line in reference.split(separator: "\n", omittingEmptySubsequences: true) {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard columns.count == 4, let method = VietInputMethod(rawValue: columns[0]) else {
                continue
            }
            let config = columns[1]
            let keys = columns[2]
            var settings = VietTypingSettings()
            settings.method = method
            settings.modernStyle = config == "mkey"
            settings.restoreEnglish = config == "owner"
            let engine = VietTypingEngine(settings: settings)
            if config == "owner" {
                engine.isEnglishWord = EnglishDictionary.contains
            }
            let ours = VietTypingTestSupport.type(keys, engine: engine)
            let bucket = "\(method.rawValue)/\(config)/\(mapCategories["\(method.rawValue)\t\(keys)"] ?? "?")"
            mapTotals[bucket, default: 0] += 1
            if ours != columns[3] {
                mapDiffs[bucket, default: []].append("`\(keys)` → MacUtils `\(ours)` · Mkey `\(columns[3])`")
            }
        }

        var report = "| Nhóm | Số chuỗi | Khác | Khớp |\n| --- | --- | --- | --- |\n"
        for bucket in mapTotals.keys.sorted() {
            let total = mapTotals[bucket]!
            let diffs = mapDiffs[bucket]?.count ?? 0
            report += "| \(bucket) | \(total) | \(diffs) | \(String(format: "%.2f", Double(total - diffs) / Double(total) * 100))% |\n"
        }
        for bucket in mapDiffs.keys.sorted() {
            report += "\n## \(bucket)\n\n" + mapDiffs[bucket]!.map { "- \($0)" }.joined(separator: "\n") + "\n"
        }
        if let reportPath = environment["MACUTILS_PARITY_REPORT"] {
            try report.write(toFile: reportPath, atomically: true, encoding: .utf8)
        }
        let total = mapTotals.values.reduce(0, +)
        let diffs = mapDiffs.values.map(\.count).reduce(0, +)
        print("Parity: \(total - diffs)/\(total) identical, \(diffs) different")
    }
}

/// SplitMix64, so the random sequences are the same on every run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
