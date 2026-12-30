#if canImport(WidgetKit) && (os(iOS) || os(watchOS))
    import BalanceDesignSystem
    import SwiftUI
    import WidgetKit

    struct GlanceEntry: TimelineEntry {
        let date: Date
        let snapshot: GlanceSnapshot
    }

    struct GlanceProvider: TimelineProvider {
        let store: GlanceStore?

        func placeholder(in context: Context) -> GlanceEntry {
            GlanceEntry(date: Date(), snapshot: .empty)
        }

        func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
            let now = Date()
            completion(GlanceEntry(date: now, snapshot: (store?.read() ?? .empty).content(at: now)))
        }

        /// One entry now, and one for the moment the reading becomes old. The app reloads the
        /// timeline when it has something new, so the widget uses little of its daily budget.
        func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
            let now = Date()
            let snapshot = store?.read() ?? .empty
            var entries = [GlanceEntry(date: now, snapshot: snapshot.content(at: now))]
            if let expiry = snapshot.currentUntil, expiry > now {
                let later = expiry.addingTimeInterval(1)
                entries.append(GlanceEntry(date: later, snapshot: snapshot.content(at: later)))
            }
            completion(Timeline(entries: entries, policy: .never))
        }
    }

    /// Overnight HRV next to the usual range, for the Home Screen, Lock Screen, Smart Stack and
    /// watch faces.
    public struct GlanceWidget: Widget {
        /// Not tied to the main actor, because updates are requested from anywhere.
        public nonisolated static let kind = "glance"

        public init() {}

        public var body: some WidgetConfiguration {
            StaticConfiguration(kind: Self.kind, provider: GlanceProvider(store: GlanceStore.shared)) { entry in
                GlanceWidgetView(snapshot: entry.snapshot)
            }
            .configurationDisplayName("Overnight HRV")
            .description("Your latest reading next to your usual range.")
            .supportedFamilies(Self.families)
        }

        private static var families: [WidgetFamily] {
            #if os(watchOS)
                [.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner]
            #else
                [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline]
            #endif
        }
    }

    extension GlanceStore {
        /// `nil` when the app group is missing, as in unsigned builds.
        public static var shared: GlanceStore? {
            guard let group = Bundle.main.object(forInfoDictionaryKey: "BalanceAppGroup") as? String else {
                return nil
            }
            return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
                .map(GlanceStore.init(directory:))
        }
    }

    private struct GlanceWidgetView: View {
        @Environment(\.widgetFamily) private var family
        @Environment(\.colorScheme) private var colorScheme
        let snapshot: GlanceSnapshot

        var body: some View {
            content
                .containerBackground(for: .widget) {
                    #if os(iOS)
                        Aurora.gradient(for: colorScheme)
                    #else
                        Aurora.watchGradient
                    #endif
                }
        }

        @ViewBuilder private var content: some View {
            switch family {
            case .accessoryInline:
                Label("HRV \(snapshot.value ?? "–"), \(snapshot.status)", systemImage: snapshot.statusSymbol)
                    .privacySensitive()
            case .accessoryRectangular: compact
            case .accessoryCircular:
                VStack(spacing: 1) {
                    Image(systemName: snapshot.statusSymbol).font(.caption2)
                    Text(number).font(.system(.title3, design: .rounded, weight: .semibold)).privacySensitive()
                    Text("HRV").font(.system(size: 9))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("HRV \(snapshot.value ?? "no data"), \(snapshot.status)")
            #if os(watchOS)
                case .accessoryCorner:
                    Text(number)
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .widgetLabel("HRV · \(snapshot.status)")
                        .privacySensitive()
            #endif
            default: full
            }
        }

        /// Three lines, because the Lock Screen and watch faces have room for no more.
        private var compact: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(snapshot.value ?? "–")
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                    Spacer(minLength: 4)
                    Label(snapshot.status, systemImage: snapshot.statusSymbol)
                        .font(.caption2.weight(.medium))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .privacySensitive()
                if let band = snapshot.band {
                    RangeBand(band, tone: snapshot.tone ?? .calm, height: 5).privacySensitive()
                }
                Text(snapshot.isSimulated ? "HRV · Simulated" : "Overnight HRV").font(.caption2)
            }
        }

        private var full: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text("Overnight HRV").font(.caption).foregroundStyle(Surface.secondaryText)
                Text(snapshot.value ?? "–")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .privacySensitive()
                Label(snapshot.status, systemImage: snapshot.statusSymbol)
                    .font(.caption.weight(.medium))
                    .privacySensitive()
                if let band = snapshot.band {
                    RangeBand(band, tone: snapshot.tone ?? .calm, height: 5).privacySensitive()
                }
                if let measuredAt = snapshot.measuredAt {
                    Text(measuredAt, format: .dateTime.weekday().hour().minute())
                        .font(.caption2)
                        .foregroundStyle(Surface.secondaryText)
                }
                if snapshot.isSimulated { Text("Simulated").font(.caption2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        /// The value without its unit, for places with room for two or three digits.
        private var number: String {
            snapshot.value?.split(separator: " ").first.map(String.init) ?? "–"
        }
    }
#endif
