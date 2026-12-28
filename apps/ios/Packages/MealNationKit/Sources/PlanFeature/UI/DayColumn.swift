import SwiftUI

/// One day of the hour grid: its meals, and a red line at the time it is now.
struct DayColumn: View {
  let viewModel: CalendarViewModel
  let day: Day
  let hours: HourScale
  let addMeal: (WallClockTime) -> Void

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .topLeading) {
        emptySlots
        ForEach(viewModel.blocks(on: day)) { block in
          let lane = (geometry.size.width - 3) / CGFloat(block.laneCount)
          MealBlockView(block: block)
            .opacity(viewModel.isPast(block.meal) ? 0.5 : 1)
            .frame(
              width: max(0, lane - 1),
              height: hours.y(ofMinute: block.end) - hours.y(ofMinute: block.start) - 1
            )
            .offset(x: 2 + CGFloat(block.lane) * lane, y: hours.y(ofMinute: block.start))
        }
        if viewModel.now.day == day { nowLine }
      }
    }
    .overlay(alignment: .leading) { Divider() }
  }

  /// Behind the blocks, so only a tap beside them starts a meal.
  private var emptySlots: some View {
    Color.clear
      .contentShape(Rectangle())
      .onTapGesture(coordinateSpace: .local) { point in
        addMeal(WallClockTime(day: day, time: hours.time(atY: point.y)))
      }
      .accessibilityElement()
      .accessibilityLabel("Add a meal on \(day.formatted(.dateTime.weekday(.wide).day().month()))")
      .accessibilityAddTraits(.isButton)
      // VoiceOver has no point to tap, so the time starts at noon and is set in the form.
      .accessibilityAction { addMeal(WallClockTime(day: day, time: TimeOfDay(hour: 12))) }
  }

  private var nowLine: some View {
    Rectangle()
      .fill(.red)
      .frame(height: 1.5)
      .overlay(alignment: .leading) { Circle().fill(.red).frame(width: 7, height: 7) }
      .offset(y: hours.y(ofMinute: viewModel.now.time.minutes) - 0.75)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}

private struct MealBlockView: View {
  let block: MealBlock

  var body: some View {
    Text(block.meal.name)
      .font(.caption2.weight(.semibold))
      .padding(.leading, 6)
      .padding(.trailing, 2)
      .padding(.top, 2)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(Color.green.opacity(0.3))
      .overlay(alignment: .leading) { Color.green.frame(width: 3) }
      // Hides the hour lines behind the block.
      .background(.background)
      .mask(RoundedRectangle(cornerRadius: 5))
      .contentShape(Rectangle())
      // Without a gesture of its own, a tap would reach the slot behind. #12 opens the details here.
      .onTapGesture {}
      .accessibilityElement()
      .accessibilityLabel(block.meal.name)
      .accessibilityValue("\(time(block.meal.eatsAt)) to \(time(block.meal.endsAt))")
  }

  private func time(_ time: WallClockTime) -> String {
    time.formatted(.dateTime.hour().minute())
  }
}
