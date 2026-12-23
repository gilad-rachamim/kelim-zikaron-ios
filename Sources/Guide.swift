import SwiftUI

/// הדרכה ראשונה: עמוד אחד עם שלושה שלבים, כמו דף ראשון באלבום.
struct GuideView: View {
    let finish: () -> Void
    private let steps = [
        ("photo.badge.plus", "בוחרים תמונות", "סבתא, הדודים, הטיול בצפון. הכול נשאר בטלפון."),
        ("mic.fill", "מקליטים שם", "רשות: כשמוצאים זוג, שומעים \"סבתא רחל!\" בקול שלכם. המיקרופון נשאל רק אז."),
        ("square.grid.2x2.fill", "משחקים יחד", "לבד או עד שלושה. ויש גם אלבומים מוכנים להתחלה."),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button("דלג", action: finish)
                }
                Text("המשפחה שלכם על הקלפים").font(.largeTitle.bold()).multilineTextAlignment(.center)
                ForEach(steps.indices, id: \.self) { i in
                    Polaroid {
                        HStack(spacing: 14) {
                            Image(systemName: steps[i].0).font(.system(size: 34)).foregroundStyle(Look.pink).frame(width: 50)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(steps[i].1).font(.title3.bold())
                                Text(steps[i].2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                    }
                    .rotationEffect(.degrees(i % 2 == 0 ? -1.5 : 1.5))
                }
                Button(action: finish) {
                    Text("מתחילים").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("start")
            }
            .padding(24)
            .foregroundStyle(Look.ink)
        }
        .background(Look.cream.ignoresSafeArea())
    }
}
