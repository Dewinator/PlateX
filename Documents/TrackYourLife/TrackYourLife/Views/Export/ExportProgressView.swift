import SwiftUI

struct ExportProgressView: View {
    let progress: Double
    let isExporting: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            Text("EXPORTIERE DATEN...")
                .font(.system(size: 16, weight: .black))
                .foregroundColor(.white)
                .tracking(1.5)
            
            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                .scaleEffect(y: 2)
            
            Text("\(Int(progress * 100))%")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.blue)
        }
        .padding(30)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black)
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
        )
        .opacity(isExporting ? 1 : 0)
        .scaleEffect(isExporting ? 1 : 0.8)
        .animation(.easeInOut(duration: 0.3), value: isExporting)
    }
}

#Preview {
    ExportProgressView(progress: 0.7, isExporting: true)
        .preferredColorScheme(.dark)
        .background(Color.black)
}