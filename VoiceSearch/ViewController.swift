import UIKit

final class ViewController: UIViewController {
    private let micButton = UIButton(type: .system)
    private let transcriptLabel = UILabel()
    private let parsedLabel = UILabel()
    private let applyButton = UIButton(type: .system)

    private let voice = VoiceSearchController()
    private let catalog = CatalogLookup(
        makes: ["toyota","ford","honda","chevrolet","ram","gmc","nissan","bmw","mercedes","audi","tesla","kia","hyundai"],
        modelsByMake: [
            "toyota": ["camry","corolla","rav4","tacoma","4runner"],
            "ford": ["f-150","mustang","escape","explorer","focus"],
            "honda": ["civic","accord","cr-v","pilot"],
        ]
    )

    private var lastParsedFilters: VehicleFilters?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Voice → Filters"
        view.backgroundColor = .systemBackground
        setupUI()
        wireVoiceCallbacks()
    }

    private func setupUI() {
        transcriptLabel.numberOfLines = 0
        transcriptLabel.textColor = .secondaryLabel

        parsedLabel.numberOfLines = 0
        parsedLabel.textColor = .label

        micButton.setTitle("Hold to Talk", for: .normal)
        micButton.addTarget(self, action: #selector(micTouchDown), for: .touchDown)
        micButton.addTarget(self, action: #selector(micTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        applyButton.setTitle("Apply Filters", for: .normal)
        applyButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
        applyButton.isEnabled = false

        let stack = UIStackView(arrangedSubviews: [micButton, transcriptLabel, parsedLabel, applyButton])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20)
        ])
    }

    private func wireVoiceCallbacks() {
        voice.onPartialTranscript = { [weak self] text in
            DispatchQueue.main.async {
                self?.transcriptLabel.text = "Heard: \(text)"
            }
        }
        voice.onFinalTranscript = { [weak self] text in
            Task { @MainActor in
                guard let self else { return }
                self.transcriptLabel.text = "Heard: \(text)"
                let filters = await VoiceNLU.parse(text, catalog: self.catalog)
                self.lastParsedFilters = filters
                self.parsedLabel.text = self.pretty(filters: filters)
                self.applyButton.isEnabled = true
            }
        }
    }

    @objc private func micTouchDown() {
        do {
            try voice.start()
            micButton.setTitle("Listening…", for: .normal)
            applyButton.isEnabled = false
        } catch {
            transcriptLabel.text = "Mic error: \(error.localizedDescription)"
        }
    }

    @objc private func micTouchUp() {
        voice.stop()
        micButton.setTitle("Hold to Talk", for: .normal)
    }

    @objc private func applyTapped() {
        guard let filters = lastParsedFilters else { return }
        SearchCoordinator.shared.apply(filters: filters)
        let alert = UIAlertController(title: "Filters Applied", message: pretty(filters: filters), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func pretty(filters: VehicleFilters) -> String {
        var parts: [String] = []
        if !filters.makes.isEmpty { parts.append("Make: \(filters.makes.joined(separator: ", "))") }
        if !filters.models.isEmpty { parts.append("Model: \(filters.models.joined(separator: ", "))") }
        if let y1 = filters.yearMin, let y2 = filters.yearMax { parts.append("Years: \(y1)-\(y2)") }
        if let m = filters.mileageMax { parts.append("Mileage ≤ \(m)") }
        if let p = filters.priceMax { parts.append("Price ≤ \(p)") }
        if let r = filters.runAndDrive, r { parts.append("Run & Drive") }
        if !filters.saleTypes.isEmpty { parts.append("Sale: \(filters.saleTypes.map { $0.rawValue }.joined(separator: ", "))") }
        if let loc = filters.location {
            let r = loc.radiusMiles != nil ? " within \(loc.radiusMiles!) mi" : ""
            parts.append("Near: \(loc.near)\(r)")
        }
        return parts.isEmpty ? "No filters parsed" : parts.joined(separator: " • ")
    }
}
