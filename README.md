# Offline iOS AI Assistant

Hybrid offline AI Assistant running **Qwen2.5-3B** (`llama.cpp` via `LLM.swift`) for text chat and **Core ML Stable Diffusion** for on-device image generation on iPhones.

## Requirements & Dependencies

### System & Tooling Requirements
* **macOS** with **Xcode** installed (iOS SDK and command-line tools)
* **XcodeGen** (`xcodegen`) to generate `OfflineAIAssistant.xcodeproj` from `project.yml`
* **iOS Deployment Target:** iOS 17.0+ (SwiftUI, CoreML, XCTest)
* **Hardware note:** Local LLM + Core ML image generation are heavy; physical iPhone testing is recommended for real-world inference, while simulator/CI builds can run unsigned

### Swift Package Manager Dependencies (Resolved via `project.yml`)
* **LLM.swift** (`https://github.com/eastriverlee/LLM.swift`, `>= 1.0.0`) — local `llama.cpp` inference
* **ml-stable-diffusion** (`https://github.com/apple/ml-stable-diffusion`, `>= 1.0.0`) — Core ML image generation pipeline

### Model & Bundle Assets (Not Bundled in Git by Default)
* **Text model:** `Qwen2.5-3B-Instruct-Q4_K_M.gguf` (loaded via `Bundle.main.url(forResource:withExtension:)` in `LocalAIBot`)
* **Image models:** Core ML Stable Diffusion resources containing `Unet.mlmodelc` (and sibling `.mlmodelc` packages) in the app bundle

## Project Structure

* `project.yml` — XcodeGen specification for `OfflineAIAssistant`, SPM packages, and test targets
* `Sources/App.swift` — SwiftUI app entry point (`OfflineAIAssistantApp`)
* `Sources/ContentView.swift` — `LocalAIBot`, `AssistantViewModel`, prompt routing, and chat UI
* `Sources/ImageGenerator.swift` — `ImageGenerator` Core ML Stable Diffusion wrapper
* `CoreMLModels/` — Local model directory (keep optional/gitignored in CI unless tracked with Git LFS)
* `buildServer.json` — Build server config for editor integrations such as Sweetpad in VS Code

## Setup Instructions

1. **Install XcodeGen** (if not already installed):
   ```bash
   brew install xcodegen

2. **Generate the Xcode project** 
   ```bash
   xcodegen generate

3. **Add Model files** (if for full on-device runtine behaviour):
   
   Place `Qwen2.5-3B-Instruct-Q4_K_M.gguf` in `CoreMLModels/` so it matches the resource rules in `project.yml.`

   Include your compiled Core ML Stable Diffusion .mlmodelc packages (including Unet.mlmodelc) in the app's bundle resources.

4. **Open and Build**

   `Xcode:` - Open OfflineAIAssistant.xcodeproj, configure signing under Signing & Capabilities if deploying to a physical iPhone, and build.

   `VS Code / Sweetpad:` - Use the Sweetpad build/clean commands backed by buildServer.json.

## Building & Testing (CLI &CI/CD)

1. **Unsigned Simulator Test Build** (Match CI)
   ```bash 
   xcodebuild build-for-testing \
  -project OfflineAIAssistant.xcodeproj \
  -scheme OfflineAIAssistant \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

2. **Running Unit Tests on a Simulator**

   ```bash
   xcodebuild test \
  -project OfflineAIAssistant.xcodeproj \
  -scheme OfflineAIAssistant \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO


