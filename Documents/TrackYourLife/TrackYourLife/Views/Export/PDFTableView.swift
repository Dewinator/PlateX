import SwiftUI

struct PDFTableView: View {
    let entries: [TimeEntry]
    let project: Project
    let pageNumber: Int
    let totalPages: Int
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            pdfTableHeader
            
            // Table Content
            VStack(spacing: 1) {
                // Table Header Row
                tableHeaderRow
                
                // Data Rows
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    tableDataRow(entry: entry, isEven: index % 2 == 0)
                }
            }
            
            Spacer()
            
            // Footer
            pdfTableFooter
        }
        .padding(40)
        .background(Color.white)
    }
    
    private var pdfTableHeader: some View {
        VStack(spacing: 12) {
            HStack {
                Circle()
                    .fill(project.color)
                    .frame(width: 16, height: 16)
                
                Text("\(project.name) - Zeiteinträge")
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(.black)
                
                Spacer()
                
                Text("Seite \(pageNumber) von \(totalPages)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Rectangle()
                .fill(project.color)
                .frame(height: 2)
        }
        .padding(.bottom, 20)
    }
    
    private var tableHeaderRow: some View {
        HStack {
            Text("DATUM")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("KATEGORIE")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("TIMER-TYP")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("DAUER")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.black)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.gray.opacity(0.1))
    }
    
    private func tableDataRow(entry: TimeEntry, isEven: Bool) -> some View {
        let category = project.categories.first { $0.id == entry.categoryId }
        
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(formatDate(entry.startTime))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.black)
                
                Text(formatTime(entry.startTime))
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 6) {
                Circle()
                    .fill(category?.color ?? .gray)
                    .frame(width: 6, height: 6)
                
                Text(category?.name ?? "Unbekannt")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.black)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(entry.timerFunction.rawValue)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text(formatDuration(entry.duration))
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.black)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .background(isEven ? Color.gray.opacity(0.05) : Color.clear)
    }
    
    private var pdfTableFooter: some View {
        HStack {
            Text("Generiert am \(Date().formatted(.dateTime.day().month().year().hour().minute()))")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.gray)
            
            Spacer()
            
            Text("TrackYourLife Export")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.gray)
        }
        .padding(.top, 20)
    }
    
    // MARK: - Formatters
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return String(format: "%dh %02dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
}