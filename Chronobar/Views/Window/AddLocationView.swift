import SwiftUI

/// The sheet for adding a location: search the city list by city or country, or type any IANA zone name
/// such as "Asia/Dubai". Return adds the highlighted result; Escape cancels.
struct AddLocationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    /// Called with the new location's id after it is added, so the window can select it.
    let onAdded: (UUID?) -> Void

    @State private var query: String
    @State private var picked: String?
    @FocusState private var searchFocused: Bool

    init(initialQuery: String = "", onAdded: @escaping (UUID?) -> Void) {
        _query = State(initialValue: initialQuery)
        _picked = State(initialValue: Self.firstResultID(for: initialQuery))
        self.onAdded = onAdded
    }

    private var cities: [CityTimeZone] { CityTimeZoneMap.search(query) }
    private var zones: [String] { CityTimeZoneMap.zoneIdentifiers(matching: query) }

    private static func firstResultID(for query: String) -> String? {
        CityTimeZoneMap.search(query).first?.id ?? CityTimeZoneMap.zoneIdentifiers(matching: query).first.map(zoneRowID)
    }

    private static func zoneRowID(_ identifier: String) -> String { "zone:" + identifier }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add Location")
                .font(.headline)

            searchField

            results

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Cancel adding a location")
                Button("Add") { addPicked() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(pickedLocation == nil)
                    .accessibilityLabel("Add the selected location")
            }
        }
        .padding(16)
        .frame(width: 440, height: 520)
        .onAppear { searchFocused = true }
    }

    // MARK: - Pieces

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search city, country or time zone", text: $query)
                .textFieldStyle(.plain)
                .focused($searchFocused)
                .accessibilityLabel("Search cities, countries or time zones")
                .onSubmit { addPicked() }
                .onChange(of: query) { newQuery in
                    // Return adds the best match, without needing the list.
                    picked = Self.firstResultID(for: newQuery)
                }
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear the search")
                .help("Clear the search")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(nsColor: .separatorColor)))
    }

    @ViewBuilder
    private var results: some View {
        let cities = self.cities
        let zones = self.zones
        if cities.isEmpty && zones.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("No match for \u{201C}\(query)\u{201D}")
                    .font(.headline)
                Text("Try a city or country, or type a time zone name such as Asia/Dubai.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)
        } else {
            List(selection: $picked) {
                if !cities.isEmpty {
                    Section(query.isEmpty ? "All cities" : "Cities") {
                        ForEach(cities) { city in
                            cityRow(city).tag(city.id)
                        }
                    }
                }
                if !zones.isEmpty {
                    Section("Time zones") {
                        ForEach(zones, id: \.self) { identifier in
                            zoneRow(identifier).tag(Self.zoneRowID(identifier))
                        }
                    }
                }
            }
            .listStyle(.inset)
            .accessibilityLabel("Search results")
        }
    }

    private func cityRow(_ city: CityTimeZone) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(city.label)
                Text(city.country)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isAdded(identifier: city.identifier, label: city.label) {
                addedMark
            } else {
                Text(city.identifier)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { picked = city.id; addPicked() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(city.label), \(city.country), \(city.identifier)"
                            + (isAdded(identifier: city.identifier, label: city.label) ? ", already added" : ""))
    }

    private func zoneRow(_ identifier: String) -> some View {
        HStack {
            Text(identifier)
            Spacer()
            if isAdded(identifier: identifier, label: AppState.defaultLabel(for: identifier)) {
                addedMark
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { picked = Self.zoneRowID(identifier); addPicked() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Time zone \(identifier)"
                            + (isAdded(identifier: identifier, label: AppState.defaultLabel(for: identifier)) ? ", already added" : ""))
    }

    private var addedMark: some View {
        Label("Added", systemImage: "checkmark")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    // MARK: - Adding

    /// What the highlighted row would add, unless it is already saved.
    private var pickedLocation: (identifier: String, label: String?, city: CityTimeZone?)? {
        guard let picked else { return nil }
        if picked.hasPrefix("zone:") {
            let identifier = String(picked.dropFirst("zone:".count))
            return isAdded(identifier: identifier, label: AppState.defaultLabel(for: identifier)) ? nil : (identifier, nil, nil)
        }
        guard let city = CityTimeZoneMap.all.first(where: { $0.id == picked }),
              !isAdded(identifier: city.identifier, label: city.label) else { return nil }
        return (city.identifier, city.label, city)
    }

    private func addPicked() {
        guard let location = pickedLocation else { return }
        appState.addZone(identifier: location.identifier, label: location.label,
                         country: location.city?.country,
                         latitude: location.city?.latitude, longitude: location.city?.longitude)
        onAdded(appState.savedZones.last?.id)
        dismiss()
    }

    private func isAdded(identifier: String, label: String) -> Bool {
        appState.savedZones.contains { $0.identifier == identifier && $0.label == label }
    }
}
