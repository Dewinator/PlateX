import SwiftUI

struct PDFTimelineView: View {
    let data: TimelineData
    let project: Project
    
    var body: some View {
        VStack(spacing: 16) {
            // 24-Hour Grid
            hourlyActivityBars
            
            // Hour Labels
            hourLabels
        }
    }
    
    private var hourlyActivityBars: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(data.timeSlots, id: \.hour) { slot in
                VStack(spacing: 4) {
                    Rectangle()
                        .fill(slot.dominantCategory?.color ?? .gray)
                        .frame(width: 8, height: max(4, CGFloat(slot.activity) * 60))
                    
                    if slot.hour % 6 == 0 {
                        Text("\(slot.hour)")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.black)
                    }
                }
            }
        }
        .frame(height: 80)
    }
    
    private var hourLabels: some View {
        HStack {
            ForEach([0, 6, 12, 18], id: \.self) { hour in
                Text("\(hour):00")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}