import Foundation

/// 从一段文字里识别出的日期。
public struct ParsedDate: Equatable, Sendable {
    /// 在原文中的位置，用于高亮。
    public let range: Range<String.Index>
    /// 命中的原文片段，例如「下周三 3 点」。
    public let matchedText: String
    /// 解析出的时间点。
    public let date: Date
    /// 原文是否包含具体时刻；只有日期时为 false（此时按当天 9:00 处理）。
    public let hasTime: Bool
}

/// 中文日期解析器。
///
/// 只取正文中**第一个**日期表达；若紧跟其后（8 个字符内）有时刻表达，则合并为同一时间点。
/// 全部为纯函数，参考时间与日历由外部注入，便于测试。
public enum ChineseDateParser {

    // MARK: - 对外入口

    public static func parseFirst(
        in text: String,
        reference: Date,
        calendar: Calendar
    ) -> ParsedDate? {
        guard !text.isEmpty else { return nil }

        let nsText = text as NSString
        guard let dateToken = firstDateToken(in: nsText) else { return nil }

        let afterDate = dateToken.range.location + dateToken.range.length
        let windowEnd = min(nsText.length, afterDate + 8)
        let window = NSRange(location: afterDate, length: max(0, windowEnd - afterDate))
        let timeToken = firstTimeToken(in: nsText, within: window)

        let matchEnd = timeToken.map { $0.range.location + $0.range.length } ?? afterDate
        let combined = NSRange(location: dateToken.range.location, length: matchEnd - dateToken.range.location)
        guard let swiftRange = Range(combined, in: text) else { return nil }

        guard let day = resolveDay(dateToken.kind, reference: reference, calendar: calendar) else { return nil }

        var components = DateComponents()
        components.year = day.year
        components.month = day.month
        components.day = day.day
        components.hour = timeToken?.hour ?? 9
        components.minute = timeToken?.minute ?? 0
        components.timeZone = calendar.timeZone

        guard let date = calendar.date(from: components) else { return nil }

        return ParsedDate(
            range: swiftRange,
            matchedText: String(text[swiftRange]),
            date: date,
            hasTime: timeToken != nil
        )
    }

    // MARK: - 内部类型

    private enum DateKind {
        /// 相对天数：今天 0、明天 1、昨天 -1 …
        case offset(Int)
        /// 星期几。weekday 采用 Calendar 约定：1=周日 … 7=周六。
        case weekday(weekOffset: Int, weekday: Int, allowPast: Bool)
        /// 年月日；year 为 nil 表示使用当前年份。
        case absolute(year: Int?, month: Int, day: Int)
    }

    private struct DateToken {
        let range: NSRange
        let kind: DateKind
    }

    private struct TimeToken {
        let range: NSRange
        let hour: Int
        let minute: Int
    }

    // MARK: - 正则

    private static let relativeRegex = try! NSRegularExpression(
        pattern: "(大后天|后天|明天|今天|昨天|前天)"
    )

    private static let weekdayRegex = try! NSRegularExpression(
        pattern: "(下下|下|这|本)?(?:周|星期|礼拜)([一二三四五六日天])"
    )

    private static let absoluteRegex = try! NSRegularExpression(
        pattern: "(?:(\\d{4})年)?(\\d{1,2})月(\\d{1,2})[日号]"
    )

    private static let daysLaterRegex = try! NSRegularExpression(
        pattern: "(\\d{1,2})\\s*天后"
    )

    private static let clockRegex = try! NSRegularExpression(
        pattern: "(凌晨|早上|上午|中午|下午|傍晚|晚上)?\\s*(\\d{1,2})\\s*[点时]\\s*(半|\\d{1,2})?\\s*分?"
    )

    private static let colonRegex = try! NSRegularExpression(
        pattern: "(\\d{1,2}):(\\d{2})"
    )

    // MARK: - 扫描

    private static func firstDateToken(in nsText: NSString) -> DateToken? {
        let full = NSRange(location: 0, length: nsText.length)
        var tokens: [DateToken] = []

        if let token = relativeToken(in: nsText, range: full) { tokens.append(token) }
        if let token = weekdayToken(in: nsText, range: full) { tokens.append(token) }
        if let token = absoluteToken(in: nsText, range: full) { tokens.append(token) }
        if let token = daysLaterToken(in: nsText, range: full) { tokens.append(token) }

        return tokens.min { $0.range.location < $1.range.location }
    }

    private static func relativeToken(in nsText: NSString, range: NSRange) -> DateToken? {
        guard let match = relativeRegex.firstMatch(in: nsText as String, range: range) else { return nil }
        let word = nsText.substring(with: match.range(at: 1))
        let offset: Int
        switch word {
        case "今天": offset = 0
        case "明天": offset = 1
        case "后天": offset = 2
        case "大后天": offset = 3
        case "昨天": offset = -1
        case "前天": offset = -2
        default: return nil
        }
        return DateToken(range: match.range, kind: .offset(offset))
    }

    private static func weekdayToken(in nsText: NSString, range: NSRange) -> DateToken? {
        guard let match = weekdayRegex.firstMatch(in: nsText as String, range: range) else { return nil }

        let prefixRange = match.range(at: 1)
        let prefix = prefixRange.location == NSNotFound ? nil : nsText.substring(with: prefixRange)
        let dayChar = nsText.substring(with: match.range(at: 2))

        let weekday: Int
        switch dayChar {
        case "一": weekday = 2
        case "二": weekday = 3
        case "三": weekday = 4
        case "四": weekday = 5
        case "五": weekday = 6
        case "六": weekday = 7
        case "日", "天": weekday = 1
        default: return nil
        }

        let weekOffset: Int
        let allowPast: Bool
        switch prefix {
        case "下": weekOffset = 1; allowPast = false
        case "下下": weekOffset = 2; allowPast = false
        case "这", "本": weekOffset = 0; allowPast = true
        default: weekOffset = 0; allowPast = false
        }

        return DateToken(range: match.range, kind: .weekday(weekOffset: weekOffset, weekday: weekday, allowPast: allowPast))
    }

    private static func absoluteToken(in nsText: NSString, range: NSRange) -> DateToken? {
        guard let match = absoluteRegex.firstMatch(in: nsText as String, range: range) else { return nil }

        let yearRange = match.range(at: 1)
        let year = yearRange.location == NSNotFound ? nil : Int(nsText.substring(with: yearRange))
        guard let month = Int(nsText.substring(with: match.range(at: 2))),
              let day = Int(nsText.substring(with: match.range(at: 3))) else { return nil }

        return DateToken(range: match.range, kind: .absolute(year: year, month: month, day: day))
    }

    private static func daysLaterToken(in nsText: NSString, range: NSRange) -> DateToken? {
        guard let match = daysLaterRegex.firstMatch(in: nsText as String, range: range),
              let days = Int(nsText.substring(with: match.range(at: 1))) else { return nil }
        return DateToken(range: match.range, kind: .offset(days))
    }

    private static func firstTimeToken(in nsText: NSString, within range: NSRange) -> TimeToken? {
        guard range.length > 0 else { return nil }
        let text = nsText as String

        if let match = colonRegex.firstMatch(in: text, range: range),
           let hour = Int(nsText.substring(with: match.range(at: 1))),
           let minute = Int(nsText.substring(with: match.range(at: 2))) {
            return TimeToken(range: match.range, hour: hour, minute: minute)
        }

        guard let match = clockRegex.firstMatch(in: text, range: range) else { return nil }

        let meridiemRange = match.range(at: 1)
        let meridiem = meridiemRange.location == NSNotFound ? nil : nsText.substring(with: meridiemRange)

        guard let hour = Int(nsText.substring(with: match.range(at: 2))) else { return nil }

        let minuteRange = match.range(at: 3)
        var minute = 0
        if minuteRange.location != NSNotFound {
            let minuteText = nsText.substring(with: minuteRange)
            if minuteText == "半" {
                minute = 30
            } else if let parsed = Int(minuteText) {
                minute = parsed
            }
        }

        guard let resolved = resolveTime(meridiem: meridiem, hour: hour, minute: minute) else { return nil }
        return TimeToken(range: match.range, hour: resolved.hour, minute: resolved.minute)
    }

    // MARK: - 解析

    private static func resolveTime(meridiem: String?, hour: Int, minute: Int) -> (hour: Int, minute: Int)? {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        var resolvedHour = hour

        switch meridiem {
        case "凌晨", "早上", "上午":
            if resolvedHour == 12 { resolvedHour = 0 }
        case "中午":
            if resolvedHour < 11 { resolvedHour += 12 }
        case "下午", "傍晚", "晚上":
            if resolvedHour < 12 { resolvedHour += 12 }
        default:
            break
        }

        guard (0...23).contains(resolvedHour) else { return nil }
        return (resolvedHour, minute)
    }

    private static func resolveDay(
        _ kind: DateKind,
        reference: Date,
        calendar: Calendar
    ) -> (year: Int, month: Int, day: Int)? {
        switch kind {
        case .offset(let days):
            guard let date = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: reference)) else { return nil }
            return yearMonthDay(of: date, calendar: calendar)

        case .weekday(let weekOffset, let weekday, let allowPast):
            let today = calendar.startOfDay(for: reference)
            guard let monday = mondayOfWeek(containing: today, calendar: calendar) else { return nil }

            // Calendar 的 weekday：1=周日…7=周六。转成「距周一的天数」。
            let indexFromMonday = (weekday + 5) % 7
            guard var target = calendar.date(byAdding: .day, value: indexFromMonday, to: monday) else { return nil }
            if weekOffset != 0 {
                guard let shifted = calendar.date(byAdding: .day, value: weekOffset * 7, to: target) else { return nil }
                target = shifted
            }
            if !allowPast && target < today {
                guard let shifted = calendar.date(byAdding: .day, value: 7, to: target) else { return nil }
                target = shifted
            }
            return yearMonthDay(of: target, calendar: calendar)

        case .absolute(let year, let month, let day):
            let currentYear = calendar.component(.year, from: reference)
            var components = DateComponents()
            components.year = year ?? currentYear
            components.month = month
            components.day = day
            components.timeZone = calendar.timeZone

            guard let candidate = calendar.date(from: components) else { return nil }

            if year == nil && candidate < calendar.startOfDay(for: reference) {
                components.year = currentYear + 1
                guard let rolled = calendar.date(from: components) else { return nil }
                return yearMonthDay(of: rolled, calendar: calendar)
            }
            return yearMonthDay(of: candidate, calendar: calendar)
        }
    }

    private static func mondayOfWeek(containing date: Date, calendar: Calendar) -> Date? {
        let weekday = calendar.component(.weekday, from: date)
        let indexFromMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -indexFromMonday, to: date)
    }

    private static func yearMonthDay(of date: Date, calendar: Calendar) -> (year: Int, month: Int, day: Int)? {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else { return nil }
        return (year, month, day)
    }
}
