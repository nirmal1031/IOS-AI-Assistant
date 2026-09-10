import Foundation
import StableDiffusion
import UIKit
import CoreML


@MainActor
class ImageGenerator: ObservableObject {
    @Published var generatedImage: UIImage?
    @Published var isGenerating: Bool = false
    @Published var statusMessage: String = "Ready"

    private var pipeline: StableDiffusionPipeline?

    init() {
        loadPipeline()
    }

    private func loadPipeline() {
        Task.detached(priority: .userInitiated) {
            // Locate Unet.mlmodelc directly in the bundle root
            guard let unetURL = Bundle.main.url(forResource: "Unet", withExtension: "mlmodelc") else {
                print("Error: Could not find Unet.mlmodelc in bundle resources.")
                return
            }

            // Get the parent folder containing all .mlmodelc packages
            let resourceURL = unetURL.deletingLastPathComponent()

            let config = MLModelConfiguration()
            config.computeUnits = .cpuAndNeuralEngine

            do { 
                let currentPipeline = try StableDiffusionPipeline(
                    resourcesAt: resourceURL,
                    controlNet: [],
                    configuration: config,
                    disableSafety: true
                )
                try currentPipeline.loadResources()

                await MainActor.run {
                    self.pipeline = currentPipeline
                    self.statusMessage = "Ready to generate images."
                    print("CoreML Stable Diffusion successfully initialized!")
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Error loading CoreML models."
                }
                print("Failed to load CoreML Stable Diffusion pipeline: \(error)")
            
            
            }
        }
    }

    func generate(prompt: String) async {
        guard let pipeline = pipeline else {
            statusMessage = "Image model loading..."
            return
        }

        isGenerating = true
        statusMessage = "Rendering image on Neural Engine..."

        //LCM generation parameters: 4 steps for real time speed
        var config = StableDiffusionPipeline.Configuration(prompt: prompt)
        config.stepCount = 4
        config.guidanceScale = 1.0
        config.schedulerType = .dpmSolverMultistepScheduler



        do {
            let cgImages = try pipeline.generateImages(configuration: config) { progress in 
                Task { @MainActor in 
                    self.statusMessage = "Step \(progress.step) of \(progress.stepCount)..."
                }
                return true // continue generation
            }

            if let cgImage = cgImages.first, let validCGImage = cgImage {
                self.generatedImage = UIImage(cgImage: validCGImage)
            }

        }catch {
            print("Generation failed: \(error)")
        }

        isGenerating = false
    }
}
