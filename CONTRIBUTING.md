# Contributing to Chawa

Thank you for your interest in **Chawa: Design and Development of a Trust-Centered Mobile E-Commerce Application**, a Final Year Design Project developed at **Daffodil International University**.

---

## 1. Development Workflow

1. **Fork & Clone the Repository:**
   ```bash
   git clone https://github.com/Mohini3183/chawa.git
   cd chawa
   ```
2. **Install Dependencies:**
   ```bash
   flutter pub get
   ```
3. **Create a Feature or Fix Branch:**
   ```bash
   git checkout -b feat/your-feature-name
   ```

---

## 2. Code Quality & Verification Standards

Before submitting a Pull Request, ensure that all static checks and automated test suites pass:

1. **Static Analysis (Zero Issues Required):**
   ```bash
   flutter analyze
   ```
2. **Automated Test Suite (All 14 Subsystems Must Pass):**
   ```powershell
   .\run_all_tests.ps1
   ```
   Or run `flutter test` directly on macOS/Linux/Windows.

---

## 3. Security & Privacy Requirements

- **Never hardcode API keys, tokens, passwords, or private keys** in Dart, TypeScript, or configuration files.
- Use `--dart-define` and `.env` (ignored by Git) for any optional external service keys.
- Maintain strict alignment between client-side repository writes (`lib/data/repositories/`) and declarative Firestore security rules (`firestore.rules`).
