import SwiftUI
import CoreLocation

struct CitySearchView: View {
    @State private var query = ""
    @State private var results: [CLPlacemark] = []
    @State private var isSearching = false
    @State private var hasSearched = false
    @State private var errorMessage: String?

    let onSelect: (String, CLLocation) -> Void
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                    .padding()
                Divider()
                content
            }
            .navigationTitle("Search City")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel", action: onDismiss)
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if isSearching {
            Spacer()
            ProgressView("Searching...")
            Spacer()
        } else if let error = errorMessage {
            placeholderView(icon: "exclamationmark.triangle", message: error)
        } else if results.isEmpty && hasSearched {
            placeholderView(icon: "magnifyingglass", message: "No cities found for \"\(query)\".\nTry a different name.")
        } else if results.isEmpty {
            placeholderView(icon: "globe", message: "Enter a city name to search.")
        } else {
            List(results, id: \.self) { placemark in
                Button {
                    guard let location = placemark.location else { return }
                    let name = placemark.locality
                        ?? placemark.administrativeArea
                        ?? placemark.name
                        ?? query
                    onSelect(name, location)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(placemark.locality ?? placemark.name ?? "Unknown")
                            .font(.body)
                            .foregroundColor(.primary)
                        if let state = placemark.administrativeArea,
                           let country = placemark.country {
                            Text("\(state), \(country)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if let country = placemark.country {
                            Text(country)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("City name...", text: $query)
                .submitLabel(.search)
                .onSubmit(performSearch)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                    results = []
                    hasSearched = false
                    errorMessage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }

    private func placeholderView(icon: String, message: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 44))
                .foregroundColor(.secondary)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private func performSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        hasSearched = true
        results = []
        errorMessage = nil
        CLGeocoder().geocodeAddressString(trimmed) { placemarks, error in
            DispatchQueue.main.async {
                isSearching = false
                if let error = error {
                    errorMessage = error.localizedDescription
                } else {
                    results = (placemarks ?? []).filter { $0.location != nil }
                }
            }
        }
    }
}
