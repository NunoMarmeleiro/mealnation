import SwiftUI

/// Days as columns and hours as rows. The day titles stay in place while scrolling through the hours,
/// and the hour labels while swiping through the days.
struct HourGrid: View {
  let viewModel: CalendarViewModel
  let addMeal: (WallClockTime) -> Void

  fileprivate static let labelWidth: CGFloat = 44

  var body: some View {
    GeometryReader { geometry in
      let width = (geometry.size.width - Self.labelWidth) / CGFloat(CalendarDays.visible)
      if width > 0 {
        ScrollingGrid(viewModel: viewModel, columnWidth: width, addMeal: addMeal)
          // Scroll offsets count in columns, so another width starts afresh.
          .id(width)
      }
    }
  }
}

private struct ScrollingGrid: View {
  let viewModel: CalendarViewModel
  let columnWidth: CGFloat
  let addMeal: (WallClockTime) -> Void

  @State private var horizontal: ScrollPosition
  @State private var vertical: ScrollPosition
  @State private var offset: GridOffset
  /// The column nearest to the left edge.
  @State private var firstColumn: Int
  @State private var isSwiping = false

  private let hours = HourScale(hourHeight: 64)

  init(
    viewModel: CalendarViewModel, columnWidth: CGFloat, addMeal: @escaping (WallClockTime) -> Void
  ) {
    self.viewModel = viewModel
    self.columnWidth = columnWidth
    self.addMeal = addMeal
    let column = viewModel.days.index(of: viewModel.leadingDay)
    let x = CGFloat(column) * columnWidth
    _firstColumn = State(initialValue: column)
    _offset = State(initialValue: GridOffset(x: x))
    _horizontal = State(initialValue: ScrollPosition(x: x))
    _vertical = State(initialValue: ScrollPosition(y: hours.top(showing: viewModel.now.time)))
  }

  private var days: CalendarDays { viewModel.days }

  /// The columns on screen and one more on each side, so that none is missing during a swipe.
  private var drawnColumns: Range<Int> {
    max(firstColumn - 1, 0)..<min(firstColumn + CalendarDays.visible + 1, days.count)
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        ZStack {
          if viewModel.isLoading {
            ProgressView().controlSize(.small).accessibilityLabel("Loading meals")
          }
        }
        .frame(width: HourGrid.labelWidth)
        DayTitles(
          days: days, today: viewModel.now.day, columns: drawnColumns, columnWidth: columnWidth,
          offset: offset)
      }
      .fixedSize(horizontal: false, vertical: true)
      Divider()
      ScrollView {
        HStack(alignment: .top, spacing: 0) {
          HourLabels(hours: hours).frame(width: HourGrid.labelWidth)
          dayColumns
        }
        .background { HourLines(hours: hours).padding(.leading, HourGrid.labelWidth) }
        .padding(.vertical, 8)
      }
      .scrollPosition($vertical)
      .onScrollGeometryChange(for: CGRect.self, of: \.visibleRect) { offset.visible = $1 }
    }
    .onChange(of: viewModel.jump) { _, jump in
      guard let jump else { return }
      withAnimation { show(jump.time.time) }
    }
  }

  private var dayColumns: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      ZStack(alignment: .topLeading) {
        Color.clear.frame(width: CGFloat(days.count) * columnWidth, height: hours.height)
        ForEach(drawnColumns, id: \.self) { column in
          DayColumn(viewModel: viewModel, day: days.day(at: column), hours: hours, addMeal: addMeal)
            .frame(width: columnWidth, height: hours.height)
            .offset(x: CGFloat(column) * columnWidth)
        }
      }
    }
    .scrollPosition($horizontal)
    .scrollTargetBehavior(OneDayAtATime(days: days, columnWidth: columnWidth))
    .onScrollGeometryChange(for: CGFloat.self, of: \.contentOffset.x) { _, x in
      offset.x = x
      let column = min(
        max(Int((x / columnWidth).rounded()), 0), days.count - CalendarDays.visible)
      guard column != firstColumn else { return }
      firstColumn = column
      // Passing by on the way to a jump's day must not load every day in between.
      if isSwiping { viewModel.swiped(to: days.day(at: column)) }
    }
    .onScrollPhaseChange { _, phase in
      isSwiping = phase == .interacting || phase == .decelerating
      if phase == .idle { viewModel.swiped(to: days.day(at: firstColumn)) }
    }
  }

  /// Scrolls to the first day the view model wants, and to `time` unless it is on screen already.
  private func show(_ time: TimeOfDay) {
    horizontal.scrollTo(x: CGFloat(days.index(of: viewModel.leadingDay)) * columnWidth)
    let y = hours.y(ofMinute: time.minutes)
    if y < offset.visible.minY || y > offset.visible.maxY - hours.hourHeight / 2 {
      vertical.scrollTo(y: hours.top(showing: time))
    }
  }
}

/// How far the grid is scrolled. Apart from the grid's own state, so a swipe redraws only the titles.
@MainActor @Observable
private final class GridOffset {
  var x: CGFloat
  @ObservationIgnored var visible = CGRect.zero

  init(x: CGFloat) {
    self.x = x
  }
}

extension HourScale {
  /// Where to scroll to see `time` with the two hours before it.
  fileprivate func top(showing time: TimeOfDay) -> CGFloat {
    max(0, y(ofMinute: time.minutes) - 2 * hourHeight)
  }
}

private struct OneDayAtATime: ScrollTargetBehavior {
  let days: CalendarDays
  let columnWidth: CGFloat

  func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
    let column = days.index(
      swipingFrom: context.originalTarget.rect.minX, to: target.rect.minX, columnWidth: columnWidth)
    target.rect.origin.x = CGFloat(column) * columnWidth
  }
}

private struct DayTitles: View {
  let days: CalendarDays
  let today: Day
  let columns: Range<Int>
  let columnWidth: CGFloat
  let offset: GridOffset

  var body: some View {
    ZStack(alignment: .topLeading) {
      ForEach(columns, id: \.self) { column in
        title(days.day(at: column))
          .frame(width: columnWidth)
          .offset(x: CGFloat(column) * columnWidth - offset.x)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .clipped()
  }

  private func title(_ day: Day) -> some View {
    let isToday = day == today
    return VStack(spacing: 1) {
      Text(day.formatted(.dateTime.weekday(.abbreviated)))
        .font(.caption)
        .foregroundStyle(isToday ? Color.red : .secondary)
      Text(day.formatted(.dateTime.day()))
        .font(.headline)
        .foregroundStyle(isToday ? Color.white : .primary)
        .padding(5)
        .background { if isToday { Circle().fill(.red) } }
    }
    .padding(.vertical, 2)
    .accessibilityElement()
    .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
    .accessibilityValue(isToday ? "Today" : "")
    .accessibilityAddTraits(.isHeader)
  }
}

private struct HourLabels: View {
  let hours: HourScale

  var body: some View {
    ZStack(alignment: .topTrailing) {
      Color.clear.frame(height: hours.height)
      ForEach(0..<24, id: \.self) { hour in
        Text(label(TimeOfDay(hour: hour)))
          .font(.caption2.monospacedDigit())
          .foregroundStyle(.secondary)
          .lineLimit(1)
          // The largest size that fits the labels' fixed width.
          .dynamicTypeSize(...DynamicTypeSize.xLarge)
          .frame(height: 0)
          .offset(y: hours.y(ofMinute: hour * 60))
      }
    }
    .padding(.trailing, 5)
    .accessibilityHidden(true)
  }

  /// "14:00", or "2 PM" where the clock has twelve hours.
  private func label(_ time: TimeOfDay) -> String {
    let is24Hours = Locale.autoupdatingCurrent.hourCycle == .zeroToTwentyThree
    return WallClockTime(day: Day(number: 0), time: time)
      .formatted(is24Hours ? .dateTime.hour().minute() : .dateTime.hour())
  }
}

private struct HourLines: View {
  let hours: HourScale

  var body: some View {
    ZStack(alignment: .topLeading) {
      ForEach(0...24, id: \.self) { hour in
        Divider().offset(y: hours.y(ofMinute: hour * 60))
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}
