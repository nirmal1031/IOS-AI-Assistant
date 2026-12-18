import SwiftUI
import LLM
import llama


// 1. Local AI Engine Initialization
class LocalAIBot: LLM{
    convenience init() {
        // Locate the .gguf model inside the Sources directory
        guard let modelURL = Bundle.main.url(forResource: "Qwen2.5-3B-Instruct-Q4_K_M", withExtension: "gguf") else {
            fatalError("Model file not found in app bundle.")
        }
        // Initialize llama.cpp context using ChatML template
        self.init(from: modelURL, template: .chatML("You are a helpful, offline AI assistant running on iPhone."))!
    }
}

class AssistantViewModel: ObservableObject {
    @Published var bot = LocalAIBot()
    @Published var isInitializing: Bool = false
    
    func resetBotAsync() async {
        isInitializing = true
        
        // Instantiate LocalAIBot off the main thread to avoid freezing SwiftUI
        let freshBot = await Task.detached(priority: .userInitiated) {
            return LocalAIBot()
        }.value
        
        self.bot = freshBot
        self.isInitializing = false
    }
}

// 2. SwiftUI Chat Interface
struct ContentView: View {
    @StateObject private var viewModel = AssistantViewModel()
    @StateObject private var imageGen = ImageGenerator()

    @State private var inputPrompt: String = ""
    @State private var isGenerating: Bool = false

    var body: some View {
        NavigationStack {
            VStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Render generated CoreML image if available
                        if let uiImage = imageGen.generatedImage{
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, minHeight: 300)
                                .cornerRadius(12)
                                .shadow(radius: 4)
                        }


                        if !viewModel.bot.output.isEmpty {
                            Text(viewModel.bot.output)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        } else {
                            Text("Ask something to run 100% offline on your iPhone...")
                                .foregroundColor(.gray)
                                .padding()
                        }

                        if imageGen.isGenerating {
                            HStack {
                                ProgressView()
                                Text(imageGen.statusMessage)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        if viewModel.isInitializing {
                            HStack {
                                ProgressView()
                                Text("Resetting engine memory...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }
                        }
                    }
                    .padding()
                }

                HStack {
                    TextField("Type a message...", text: $inputPrompt)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isGenerating || imageGen.isGenerating)

                    Button(action: generateResponse) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 30))
                    }
                    .disabled(inputPrompt.isEmpty || isGenerating || imageGen.isGenerating)
                }
                .padding()
            }
            .navigationTitle("DAMN BOT")
        }
    }


    private func generateResponse() {
        let rawText = inputPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        inputPrompt = ""

        let lower = rawText.lowercased()

        isGenerating = true

        Task {
            // 1. Asynchronously reset/re-instantiate the bot without freezing the UI
            await viewModel.resetBotAsync()

            // 2. Intercept image requests
            if isImagePrompt(lower) {
                let cleanPrompt = extractCleanImagePrompt(from: rawText, lower: lower) 
                await imageGen.generate(prompt: cleanPrompt)
                isGenerating = false
            } else {
                // 3. Route to text model
                await viewModel.bot.respond(to: rawText)
                isGenerating = false
            }
        }
    }



    internal func isImagePrompt(_ lower: String) -> Bool {
        let prefixes = [
            "/image", "generate an image", "create an image", "draw an image",
            "make an image", "generate a picture", "create a picture",
            "draw a picture", "make a picture"
        ]
        return prefixes.contains { lower.hasPrefix($0) }
    }

    internal func extractCleanImagePrompt(from rawText: String, lower: String) -> String {
        let prefixes = [
            "/image": 6, "generate an image": 16, "create an image": 15,
            "draw an image": 13, "make an image": 13, "generate a picture": 19,
            "create a picture": 18, "draw a picture": 15, "make a picture": 15
        ]

        for (prefix, length) in prefixes {
            if lower.hasPrefix(prefix) {
                return String(rawText.dropFirst(length)).trimmingCharacters(in: .whitespaces)
            }
        }
        return rawText
    }
}