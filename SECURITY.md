# Security Policy

## Project Context

**Chawa: Design and Development of a Trust-Centered Mobile E-Commerce Application** is a Final Year Design Project developed for the degree of Bachelor of Science in Computer Science and Engineering at **Daffodil International University** by **Mohini Sultana Mukta** (`201-15-3183`) and **Md. Zonayed Ahmed** (`222-15-6383`).

---

## 1. Security Architecture Overview

Chawa enforces multi-layered security controls across authentication, database access, and external service configuration:

1. **Role-Based Access Control (RBAC) in Cloud Firestore (`firestore.rules`):**
   - Separate access rules for `customer`, `seller`, `rider`, and `admin` roles.
   - Server-side field allowlists (`hasOnlyFields`, `hasRequiredFields`, `isOnlyUpdating`) prevent unauthorized privilege escalation (e.g., users cannot self-modify `role`, `adminPermissions`, `accountStatus`, or `verificationStatus`).
2. **Phone Number Privacy & Hashing:**
   - Raw phone numbers are normalized to E.164 (`+880...`) and hashed using SHA-256 (`HashUtils.hashPhone`) before creating lookup records in `loginAliases/{phoneHash}`.
3. **Immutable Audit Logging:**
   - Administrative moderation actions write append-only records to `auditLogs/{logId}` (`allow update, delete: if false;`).
4. **Secret & Credential Isolation:**
   - No private keys, service account JSON files, or third-party secret keys are committed to version control.
   - Optional build-time keys (`CHAWA_GROQ_API_KEY`, `CHAWA_SUPABASE_ANON_KEY`, `CHAWA_SUPABASE_URL`) are injected via `--dart-define` or local `.env` files excluded by `.gitignore`.

---

## 2. Credential & Environment Guidelines for Contributors

- **Never commit `.env`, `.dev.vars`, or `*firebase-adminsdk*.json` files.**
- Use `.env.example` as a reference template for local environment variables.
- Note that `lib/firebase_options.dart` and `android/app/google-services.json` contain standard public Firebase client identifiers required by the Firebase SDK; actual data security is enforced by `firestore.rules` and Firebase Authentication.
- If a private key or third-party API token is accidentally exposed, rotate or revoke the key immediately in its provider console (Google Cloud IAM, Groq Console, Supabase Dashboard, or Cloudinary Console).

---

## 3. Reporting a Vulnerability

If you discover a security vulnerability, Firestore rules bypass, or credential exposure in this repository:

1. **Do not open a public issue containing sensitive exploit details or live credentials.**
2. Contact the project authors directly through GitHub (`@Mohini3183`) or report the issue via GitHub's private vulnerability reporting feature if enabled on the repository.
3. Provide the affected file path, line numbers, and steps to reproduce the issue.
