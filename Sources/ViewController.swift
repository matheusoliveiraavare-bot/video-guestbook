import UIKit
import AVFoundation

final class ViewController: UIViewController {

    // ===== AJUSTES (troque os textos e o tempo como quiser) =====
    private let eventTitle = "Deixe seu recado em vídeo"
    private let eventSubtitle = "Toque no botão, fale olhando para o iPad e toque em Encerrar."
    private let maxDuration: TimeInterval = 120   // tempo máximo de cada recado, em segundos
    // ============================================================

    // AVFoundation
    private let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    private var previewLayer: AVCaptureVideoPreviewLayer!

    // Estado
    private var isRecording = false
    private var recordStart: Date?
    private var tickTimer: Timer?

    // UI
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let recordButton = UIButton(type: .custom)
    private let stopButton = UIButton(type: .custom)
    private let timerLabel = UILabel()
    private let recDot = UIView()
    private let thankYouLabel = UILabel()
    private let countLabel = UILabel()
    private let permissionLabel = UILabel()

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        buildUI()
        updateSavedCount()
        checkPermissionsThenConfigure()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
        if let conn = previewLayer?.connection, conn.isVideoOrientationSupported {
            conn.videoOrientation = .portrait
        }
    }

    override var prefersStatusBarHidden: Bool { return true }

    // MARK: - Permissões

    private func checkPermissionsThenConfigure() {
        requestAccess(for: .video) { [weak self] videoOK in
            guard let self = self else { return }
            self.requestAccess(for: .audio) { audioOK in
                DispatchQueue.main.async {
                    if videoOK && audioOK {
                        self.permissionLabel.isHidden = true
                        self.sessionQueue.async { self.configureSession() }
                    } else {
                        self.permissionLabel.isHidden = false
                        self.recordButton.isHidden = true
                    }
                }
            }
        }
    }

    private func requestAccess(for type: AVMediaType, completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: type) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: type) { granted in completion(granted) }
        default:
            completion(false)
        }
    }

    // MARK: - Sessão de câmera

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        // Câmera frontal
        if let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
           let videoInput = try? AVCaptureDeviceInput(device: camera),
           session.canAddInput(videoInput) {
            session.addInput(videoInput)
        }

        // Microfone
        if let mic = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: mic),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }

        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }
        movieOutput.maxRecordedDuration = CMTime(seconds: maxDuration, preferredTimescale: 600)

        session.commitConfiguration()
        session.startRunning()

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let layer = AVCaptureVideoPreviewLayer(session: self.session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = self.view.bounds
            self.view.layer.insertSublayer(layer, at: 0)
            self.previewLayer = layer
            self.view.setNeedsLayout()
        }
    }

    // MARK: - Gravação

    @objc private func startRecording() {
        guard !isRecording, movieOutput.isRecording == false else { return }
        let url = newRecordingURL()
        if let conn = movieOutput.connection(with: .video), conn.isVideoOrientationSupported {
            conn.videoOrientation = .portrait
        }
        movieOutput.startRecording(to: url, recordingDelegate: self)
        isRecording = true
        setRecordingUI(true)
        recordStart = Date()
        tickTimer = Timer.scheduledTimer(timeInterval: 0.2, target: self,
                                         selector: #selector(updateTimer),
                                         userInfo: nil, repeats: true)
    }

    @objc private func stopRecording() {
        guard isRecording else { return }
        movieOutput.stopRecording()
    }

    @objc private func updateTimer() {
        guard let start = recordStart else { return }
        let elapsed = Int(Date().timeIntervalSince(start))
        timerLabel.text = String(format: "%02d:%02d", elapsed / 60, elapsed % 60)
    }

    private func finishedRecording() {
        isRecording = false
        tickTimer?.invalidate()
        tickTimer = nil
        recordStart = nil
        setRecordingUI(false)
        updateSavedCount()
        showThankYou()
    }

    // MARK: - Arquivos

    private func recordingsFolder() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = docs.appendingPathComponent("Recados", isDirectory: true)
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    private func newRecordingURL() -> URL {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let name = "Recado_\(fmt.string(from: Date())).mov"
        return recordingsFolder().appendingPathComponent(name)
    }

    private func updateSavedCount() {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: recordingsFolder().path)) ?? []
        let n = files.filter { $0.hasSuffix(".mov") }.count
        countLabel.text = "Recados salvos: \(n)"
    }

    // MARK: - Interface

    private func buildUI() {
        // Título
        titleLabel.text = eventTitle
        titleLabel.font = .systemFont(ofSize: 40, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.layer.shadowColor = UIColor.black.cgColor
        titleLabel.layer.shadowOpacity = 0.8
        titleLabel.layer.shadowRadius = 6
        titleLabel.layer.shadowOffset = .zero

        // Subtítulo
        subtitleLabel.text = eventSubtitle
        subtitleLabel.font = .systemFont(ofSize: 20, weight: .medium)
        subtitleLabel.textColor = .white
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.layer.shadowColor = UIColor.black.cgColor
        subtitleLabel.layer.shadowOpacity = 0.8
        subtitleLabel.layer.shadowRadius = 6
        subtitleLabel.layer.shadowOffset = .zero

        // Botão gravar
        recordButton.setTitle("●  Gravar recado", for: .normal)
        recordButton.titleLabel?.font = .systemFont(ofSize: 28, weight: .bold)
        recordButton.setTitleColor(.white, for: .normal)
        recordButton.backgroundColor = UIColor(red: 0.85, green: 0.15, blue: 0.2, alpha: 1)
        recordButton.layer.cornerRadius = 40
        recordButton.contentEdgeInsets = UIEdgeInsets(top: 20, left: 40, bottom: 20, right: 40)
        recordButton.addTarget(self, action: #selector(startRecording), for: .touchUpInside)

        // Botão encerrar
        stopButton.setTitle("■  Encerrar", for: .normal)
        stopButton.titleLabel?.font = .systemFont(ofSize: 28, weight: .bold)
        stopButton.setTitleColor(.white, for: .normal)
        stopButton.backgroundColor = UIColor(white: 0.15, alpha: 0.9)
        stopButton.layer.cornerRadius = 40
        stopButton.layer.borderWidth = 2
        stopButton.layer.borderColor = UIColor.white.cgColor
        stopButton.contentEdgeInsets = UIEdgeInsets(top: 20, left: 40, bottom: 20, right: 40)
        stopButton.addTarget(self, action: #selector(stopRecording), for: .touchUpInside)
        stopButton.isHidden = true

        // Cronômetro + ponto vermelho
        timerLabel.text = "00:00"
        timerLabel.font = .monospacedDigitSystemFont(ofSize: 30, weight: .bold)
        timerLabel.textColor = .white
        timerLabel.isHidden = true
        recDot.backgroundColor = UIColor(red: 0.95, green: 0.2, blue: 0.2, alpha: 1)
        recDot.layer.cornerRadius = 9
        recDot.isHidden = true

        // Obrigado
        thankYouLabel.text = "Obrigado pelo seu recado! 💛"
        thankYouLabel.font = .systemFont(ofSize: 36, weight: .bold)
        thankYouLabel.textColor = .white
        thankYouLabel.textAlignment = .center
        thankYouLabel.numberOfLines = 0
        thankYouLabel.alpha = 0

        // Contador
        countLabel.font = .systemFont(ofSize: 15, weight: .regular)
        countLabel.textColor = UIColor(white: 1, alpha: 0.6)
        countLabel.textAlignment = .center

        // Aviso de permissão
        permissionLabel.text = "Permita o acesso à câmera e ao microfone em Ajustes para usar a cabine."
        permissionLabel.font = .systemFont(ofSize: 20, weight: .medium)
        permissionLabel.textColor = .white
        permissionLabel.textAlignment = .center
        permissionLabel.numberOfLines = 0
        permissionLabel.isHidden = true

        for v in [titleLabel, subtitleLabel, recordButton, stopButton, timerLabel,
                  recDot, thankYouLabel, countLabel, permissionLabel] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }

        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: g.topAnchor, constant: 40),
            titleLabel.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -24),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            subtitleLabel.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 24),
            subtitleLabel.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -24),

            recordButton.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            recordButton.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -60),

            stopButton.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            stopButton.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -60),

            timerLabel.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            timerLabel.topAnchor.constraint(equalTo: g.topAnchor, constant: 40),
            recDot.centerYAnchor.constraint(equalTo: timerLabel.centerYAnchor),
            recDot.trailingAnchor.constraint(equalTo: timerLabel.leadingAnchor, constant: -10),
            recDot.widthAnchor.constraint(equalToConstant: 18),
            recDot.heightAnchor.constraint(equalToConstant: 18),

            thankYouLabel.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            thankYouLabel.centerYAnchor.constraint(equalTo: g.centerYAnchor),
            thankYouLabel.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 24),
            thankYouLabel.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -24),

            countLabel.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            countLabel.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -16),

            permissionLabel.centerXAnchor.constraint(equalTo: g.centerXAnchor),
            permissionLabel.centerYAnchor.constraint(equalTo: g.centerYAnchor),
            permissionLabel.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 40),
            permissionLabel.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -40),
        ])
    }

    private func setRecordingUI(_ recording: Bool) {
        recordButton.isHidden = recording
        stopButton.isHidden = !recording
        timerLabel.isHidden = !recording
        recDot.isHidden = !recording
        titleLabel.isHidden = recording
        subtitleLabel.isHidden = recording
        countLabel.isHidden = recording
        if recording {
            timerLabel.text = "00:00"
            blinkRecDot()
        } else {
            recDot.layer.removeAllAnimations()
        }
    }

    private func blinkRecDot() {
        UIView.animate(withDuration: 0.6, delay: 0,
                       options: [.repeat, .autoreverse, .allowUserInteraction],
                       animations: { self.recDot.alpha = 0.2 }, completion: nil)
    }

    private func showThankYou() {
        recordButton.isHidden = true
        thankYouLabel.alpha = 0
        UIView.animate(withDuration: 0.4, animations: { self.thankYouLabel.alpha = 1 }) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                UIView.animate(withDuration: 0.4, animations: {
                    self.thankYouLabel.alpha = 0
                }) { _ in
                    self.titleLabel.isHidden = false
                    self.subtitleLabel.isHidden = false
                    self.countLabel.isHidden = false
                    self.recordButton.isHidden = false
                }
            }
        }
    }
}

// MARK: - Delegate de gravação

extension ViewController: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.finishedRecording()
        }
    }
}
