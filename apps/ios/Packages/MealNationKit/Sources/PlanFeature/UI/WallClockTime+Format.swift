import Foundation

extension WallClockTime {
  /// This time in the user's language. In GMT, as `pickerDate` is, so the phone's zone can't shift it.
  func formatted(_ style: Date.FormatStyle) -> String {
    var style = style
    style.timeZone = .gmt
    return pickerDate.formatted(style)
  }
}

extension Day {
  func formatted(_ style: Date.FormatStyle) -> String {
    WallClockTime(day: self, time: TimeOfDay(hour: 12)).formatted(style)
  }
}
