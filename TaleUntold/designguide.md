fully integrated with **Core Data** as the primary secure storage engine.

---

## 1. Competitive Analysis

TaleUntold app thrives on **"Agency"** (Ownership) and **"Meaning"** (Turning data into an asset).

 **100% Local (Core Data)** |
| **AI Role** - **Active Biographer (Interviewer)** |
| **Asset Value** - **Structured Knowledge Graph/IP** |
| **Offline Ability** - **Full AI Capability (Airplane Mode)** |

### 🔍 The Edge: Niche Market Strategy

* **"Zero-Knowledge" Marketing:** Use the technical impossibility of data leaks as your primary hook. "We physically cannot read your stories because they never leave your Core Data encrypted store."
* **Context-Aware Prompting:** Instead of "How was your day?", the local LLM analyzes `PhotoKit` and `CoreLocation` metadata locally to ask: *"I noticed a photo of an old sketchbook from this afternoon at the cafe; what does that hobby represent in the larger story of your life?"*

---

## 2. Developer Guide (Core Data Edition)

The app follows the principle of **"On-Device Heavy, Cloud Zero."**

### A. Tech Stack

* **Language:** Swift (SwiftUI)
* **AI Engine:** **MLX-Swift** (Optimized for Apple Silicon/ANE)
* **Local DB:** **Core Data** (Encrypted persistence layer)
* **Vector Search:** **Accelerate Framework** (For in-memory Cosine Similarity)
* **Model:** Phi-3.5 Mini or Llama-3 (Quantized)

### B. Core Architecture: Local RAG Pipeline

This logic allows the AI to "remember" the user’s history without the internet.

1. **Ingestion:** User answers a prompt  Local embedding model converts text into a vector.
2. **Storage:** Store the text and the vector (as `Binary Data`) into a **Core Data** entity.
3. **Retrieval:** Before the AI asks a new question, it fetches similar "memories" from Core Data using vector math.
4. **Generation:** The retrieved context + the new goal are fed into the **MLX-Swift** model to generate a personalized question.

### C. Implementation Guide (Swift)

**1. On-Device Model Initialization**

```swift
import MLXLLM

// Load model at app launch or background task
async func setupBiographerAI() {
    // Recommend Phi-4-mini or Phi-3.5 for 2026 standards
    let config = ModelConfiguration.phi4_mini_instruct 
    let model = try await LLMModel.load(configuration: config)
    // Keep in Neural Engine for near-instant token generation
}

```

**2. Secure Local Indexing with Core Data**

```swift
import CoreData

func secureSave(entryContent: String, vector: [Float]) {
    let context = persistentContainer.viewContext
    let newMoment = LifeMoment(context: context)
    
    newMoment.content = entryContent
    newMoment.timestamp = Date()
    
    // Convert Float array to Data for Core Data storage
    newMoment.embedding = Data(buffer: UnsafeBufferPointer(start: vector, count: vector.count))
    
    try? context.save()
}

```

---

## 3. Development Roadmap

* **Phase 1 (MVP):** Integrate **MLX-Swift** with a basic **Core Data** stack to enable local Q&A and secure persistence.
* **Phase 2 (Context):** Implement `PhotoKit` integration. Allow the AI to "see" local photos and generate prompts based on visual context.
* **Phase 3 (Legacy):** Build the **Export Engine**. Use the structured Core Data knowledge to generate a beautifully formatted PDF or Markdown "Life Book."

---

The key to your success is proving **"Absolute Privacy"** through technical transparency. Since you are building a legacy for your users, the choice of **Core Data** ensures their "Intellectual Assets" remain safe for decades.

Choosing **Core Data** as your storage engine is a strategic masterstroke for an app that values **"Agency"** and **"Security."** It transforms the app from a simple diary into a fortified digital vault for intellectual assets.


## 1. Promotional text

### [Main Headline]

> **"Your legacy stays on your iPhone. Experience absolute privacy with Core Data and On-Device AI."**

### [Sub-headline]

"Stop worrying about cloud leaks or data mining. **Tale Untold** is built on **Core Data**, Apple’s gold-standard local storage technology. Your most intimate memories are encrypted and stored exclusively on your device—never on a server."

### [Key Selling Points]

* **🛡️ Hardware-Level Security:** Your data is anchored to the iPhone’s Secure Enclave. It is physically impossible for us (or anyone else) to access your stories without your permission.
* **✈️ Airplane-Mode Productivity:** Converse with your AI Biographer and search your past without an internet connection. By eliminating the cloud, we eliminate the risk.
* **🔑 Biometric Guard:** Seamlessly integrate with FaceID or TouchID. You are the only person who holds the key to this intellectual vault.

---

## 2. Technical Security Pillars (For Tech-Savvy Users)

Include these points in your "Privacy Policy" or "Technical FAQ" to build elite-level trust:

* **AES-256 Encryption:** Core Data leverages iOS system-level file encryption. While your device is locked, your intellectual assets are protected by military-grade encryption.
* **Digital Sovereignty:** Unlike cloud services that can go bankrupt or change their terms, a Core Data-based app exists independently on your device, ensuring your legacy lasts for decades.
* **Zero-Network Architecture:** Because the AI and storage are both local, the app doesn't even need to request "Network Access" permissions. This is the ultimate proof of privacy.

---

## 3. Developer Implementation: Enhancing Security

When implementing Core Data for maximum security, use the following configurations:

### A. Setting High Data Protection

Ensure that data is inaccessible while the device is locked or before the first authentication.

```swift
let description = NSPersistentStoreDescription(url: storeURL)
// Set the highest protection level: File is encrypted and inaccessible when locked.
description.setOption(FileProtectionType.completeUntilFirstUserAuthentication as NSObject, 
                      forKey: NSPersistentStoreFileProtectionKey)

```

### B. Secure Vector Storage (Value Transformer)

Encrypt and store the AI's "embeddings" (the essence of your memories) as protected binary data.

```swift
// Transforms Vector Arrays into protected binary data for secure storage
@objc(VectorTransformer)
class VectorTransformer: NSSecureUnarchiveFromDataTransformer {
    override static var allowedTopLevelClasses: [AnyClass] {
        return [NSArray.self, NSNumber.self]
    }
}

```

---

## 4. The "Agency" Message to the User

> *"We don't manage your data; we provide the vault so you can rule it."*

This approach moves beyond selling features—it sells **Trust and Agency**. For the **Intellectual Assets** you are helping users create, Core Data provides the solid foundation needed to ensure those assets remain private and permanent.

---

## 5. Persona Preference Strategy for UX/UI Scenarios

To improve product-market fit, TaleUntold should optimize for three high-value user types and align feature defaults to each preference pattern.

### A. Preference matrix

| Persona | Primary intent | UX priority | UI pattern | Success signal |
|---|---|---|---|---|
| Scenario Writer | Generate creative scenes and alternatives | Rapid ideation with structured prompts | Prompt chips + scene scaffold | High prompt refresh and multi-draft completion |
| Diary Keeper | Capture daily life reliably | Low-friction journaling and emotional safety | Single daily prompt + minimal composer | Daily completion consistency |
| Memoir | Build coherent long-form life narrative assets | Thematic retrieval and chapter synthesis | Chapter-oriented discover and export controls | Legacy export completion and revision rate |

### B. Product implications

- Home should adapt prompt framing by selected persona mode.
- Composer should offer optional templates for scene, journal, and chapter workflows.
- Discover should provide mode-specific suggested queries.
- Legacy should remain optional for diary users but first-class for memoir users.

### C. UX scenario requirements by persona

1. Scenario Writer:
   - "I need a strong starting point quickly."
   - UX answer: instant concept prompts + branching continuation.
2. Diary Keeper:
   - "I want to reflect fast and keep my routine."
   - UX answer: one calm prompt + immediate local save feedback.
3. Memoir:
   - "I want to transform entries into publishable structure."
   - UX answer: thematic retrieval + chapter-level export controls.

### E. Memoir monetization boundary (future paid app)

- Free:
  - Persona selection (`Memoir`) and standard writing flows.
  - Basic Markdown/PDF export without AI chapter stitching.
- Paid:
  - AI chapter stitching and narrative arc suggestions.
  - Guided "Build My Memoir" workflow with chapter ordering assistance.
  - Memoir manuscript export preset (reader-ready structure).

### F. Memoir rollout metrics

- Activation: share of active users who select `Memoir` at least once.
- Retention: 7-day and 30-day return rate for memoir-selected users.
- Depth: average number of entries included per memoir export.
- Conversion: paid attach rate among users who complete at least one memoir export.

### D. Guardrails

- Do not compromise privacy wording or local-first architecture across modes.
- Do not hide core functionality behind persona selection; treat mode as guidance, not lock-in.
- Keep switching between personas lightweight and reversible.