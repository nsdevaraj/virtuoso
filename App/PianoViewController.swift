import UIKit
import LittleA
import LittleAUI
import UniformTypeIdentifiers

final class PianoViewController: UIViewController, UIDocumentPickerDelegate {
    private struct Settings: Decodable { let fps: Double }
    private let piano = LittleAView(frame: .zero)
    private let errorLabel = UILabel()
    private let resumeButton = UIButton(type: .system)
    private let openButton = UIButton(type: .system)
    private var fullScreen = false
    private var failed = false
    private var isLoading = false
    private var isPickingFile = false
    private var wasPlayingBeforePicker = false

    override var prefersStatusBarHidden: Bool { fullScreen }
    override var prefersHomeIndicatorAutoHidden: Bool { fullScreen }
    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.914, green: 0.933, blue: 0.961, alpha: 1)
        piano.resizesToViewBounds = true
        piano.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(piano)
        let safe = view.safeAreaLayoutGuide
        openButton.configuration = .tinted()
        openButton.setTitle("Open .lab", for: .normal)
        openButton.accessibilityIdentifier = "open-lab"
        openButton.addTarget(self, action: #selector(openLab), for: .touchUpInside)
        openButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(openButton)
        NSLayoutConstraint.activate([
            openButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -12),
            openButton.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -12),
            openButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            piano.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            piano.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            piano.topAnchor.constraint(equalTo: safe.topAnchor),
            piano.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
        ])
        errorLabel.numberOfLines = 0
        errorLabel.textColor = .systemRed
        errorLabel.backgroundColor = .systemBackground
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.accessibilityIdentifier = "piano-error"
        errorLabel.isHidden = true
        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(errorLabel)
        resumeButton.configuration = .filled()
        resumeButton.setTitle("Resume", for: .normal)
        resumeButton.accessibilityIdentifier = "piano-resume"
        resumeButton.addTarget(self, action: #selector(resume), for: .touchUpInside)
        resumeButton.isHidden = true
        resumeButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(resumeButton)
        NSLayoutConstraint.activate([
            errorLabel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 20),
            errorLabel.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
            errorLabel.topAnchor.constraint(equalTo: piano.topAnchor, constant: 12),
            resumeButton.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            resumeButton.centerYAnchor.constraint(equalTo: safe.centerYAnchor),
        ])
        piano.onError = { [weak self] error in self?.showError(error) }
        piano.onPlaybackChanged = { [weak self] playing in
            guard let self else { return }
            self.resumeButton.isHidden = playing || self.failed || self.isLoading || self.isPickingFile
        }
        piano.onEvents = { [weak self] events in
            guard let self else { return }
            for event in events {
                if event.name == "fullscreen" {
                    self.fullScreen.toggle()
                    self.setNeedsStatusBarAppearanceUpdate()
                    self.setNeedsUpdateOfHomeIndicatorAutoHidden()
                } else if event.name == "openLessonConverter" {
                    self.openLessonConverter()
                } else if event.name == "copyRecordedLesson" {
                    self.copyRecordedLesson()
                }
            }
        }
        loadScene()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !failed, !isLoading, !isPickingFile, piano.engine != nil { resume() }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        pause()
    }

    func pause() { piano.pause() }
    func dispose() { piano.dispose() }

    @objc private func openLab() {
        guard !isLoading, !isPickingFile else { return }
        let menu = UIAlertController(title: "Open .lab", message: nil, preferredStyle: .actionSheet)
        menu.addAction(UIAlertAction(title: "Choose File", style: .default) { [weak self] _ in
            self?.chooseLabFile()
        })
        menu.addAction(UIAlertAction(title: "Enter Web URL", style: .default) { [weak self] _ in
            self?.enterLabURL()
        })
        menu.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(menu, animated: true)
    }

    private func chooseLabFile() {
        wasPlayingBeforePicker = piano.isPlaying
        isPickingFile = true
        pause()
        resumeButton.isHidden = true
        let picker = UIDocumentPickerViewController(
            forOpeningContentTypes: [UTType(importedAs: "com.littlea.lab")],
            asCopy: true
        )
        picker.delegate = self
        picker.modalPresentationStyle = .fullScreen
        present(picker, animated: true)
    }

    private func enterLabURL() {
        let alert = UIAlertController(title: "Open Web .lab", message: "Enter an HTTP or HTTPS URL.", preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "https://example.com/game.lab"
            textField.keyboardType = .URL
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Open", style: .default) { [weak self, weak alert] _ in
            let text = alert?.textFields?.first?.text?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard let url = URL(string: text),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  url.host != nil,
                  url.pathExtension.lowercased() == "lab" else {
                self?.showError(LittleAError.apiFailure("Enter a valid HTTP or HTTPS URL ending in .lab."))
                return
            }
            self?.loadScene(from: url)
        })
        present(alert, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        isPickingFile = false
        guard let url = urls.first else {
            showError(LittleAError.apiFailure("No LAB file was selected."))
            return
        }
        loadScene(from: url)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        isPickingFile = false
        if wasPlayingBeforePicker && !failed {
            resume()
        } else {
            resumeButton.isHidden = failed || piano.engine == nil
        }
    }

    private func loadScene(from selectedURL: URL? = nil) {
        isLoading = true
        openButton.isEnabled = false
        pause()
        resumeButton.isHidden = true
        errorLabel.isHidden = true
        Task { @MainActor in
            defer {
                isLoading = false
                openButton.isEnabled = true
                resumeButton.isHidden = piano.isPlaying || failed || piano.engine == nil
            }
            do {
                let fps: Double?
                let bundleData: Data
                if let selectedURL {
                    guard selectedURL.pathExtension.lowercased() == "lab" else {
                        throw LittleAError.apiFailure("Choose a .lab file.")
                    }
                    fps = nil
                    if let scheme = selectedURL.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                        let (data, response) = try await URLSession.shared.data(from: selectedURL)
                        guard let httpResponse = response as? HTTPURLResponse,
                              (200...299).contains(httpResponse.statusCode) else {
                            throw LittleAError.apiFailure("Could not download the .lab file.")
                        }
                        bundleData = data
                    } else {
                        let accessing = selectedURL.startAccessingSecurityScopedResource()
                        defer { if accessing { selectedURL.stopAccessingSecurityScopedResource() } }
                        bundleData = try Data(contentsOf: selectedURL, options: .mappedIfSafe)
                    }
                } else {
                    guard let lab = Bundle.main.url(forResource: "game", withExtension: "lab", subdirectory: "Game"),
                          let config = Bundle.main.url(forResource: "game", withExtension: "json", subdirectory: "Game") else {
                        throw LittleAError.apiFailure("The piano bundle is missing. Re-export the iOS app.")
                    }
                    fps = try JSONDecoder().decode(Settings.self, from: Data(contentsOf: config)).fps
                    bundleData = try Data(contentsOf: lab, options: .mappedIfSafe)
                }
                try await piano.load(bundleData: bundleData, framesPerSecond: fps)
                failed = false
                if view.window != nil && UIApplication.shared.applicationState == .active { resume() }
            } catch { showError(error) }
        }
    }

    private func openLessonConverter() {
        guard let url = URL(string: "https://pianolesson-tau.vercel.app/") else { return }
        UIApplication.shared.open(url)
    }

    private func copyRecordedLesson() {
        guard let lesson = try? piano.engine?.dataText(path: "recording.lesson"), !lesson.isEmpty else { return }
        UIPasteboard.general.string = lesson
    }

    @objc private func resume() {
        do {
            try piano.play()
            piano.becomeFirstResponder()
        } catch { showError(error) }
    }

    private func showError(_ error: Error) {
        failed = true
        piano.pause()
        resumeButton.isHidden = true
        errorLabel.text = "Unable to play scene: \(error.localizedDescription)"
        errorLabel.isHidden = false
        NSLog("[Swag] %@", String(describing: error))
        UIAccessibility.post(notification: .announcement, argument: errorLabel.text)
    }
}
