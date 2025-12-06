//
//  CameraView.swift
//  VoiceHelper
//

import SwiftUI
import AVFoundation
import Combine

struct CameraView: View {

    @Environment(\.dismiss) private var dismiss
    @StateObject private var cameraService = CameraService()

    @State private var showSavedLabel = false

    var body: some View {
        ZStack {
            CameraPreview(session: cameraService.session)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Circle())
                    }
                    .padding()

                    Spacer()
                }

                Spacer()

                if showSavedLabel {
                    Text("Фото збережено")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .padding(.bottom, 16)
                        .transition(.opacity)
                }

                Button {
                    cameraService.capturePhoto()
                } label: {
                    ZStack {
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 4)
                            .frame(width: 80, height: 80)

                        Circle()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: 64, height: 64)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            cameraService.startSessionIfAuthorized()
        }
        .onDisappear {
            cameraService.stopSession()
        }
        .onReceive(cameraService.$lastSavedImage.compactMap { $0 }) { _ in
            // коли зʼявилось нове фото – показуємо напис "Фото збережено"
            withAnimation {
                showSavedLabel = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation {
                    showSavedLabel = false
                }
            }
        }
    }
}

// MARK: - UIViewRepresentable превʼю

private struct CameraPreview: UIViewRepresentable {

    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) { }
}

private final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}
