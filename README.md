# CipherVault - Enterprise C++ & MySQL Secure Password Manager

A high-performance, enterprise-grade graphical user interface (GUI) and interactive command-line application built in **Modern C++ (C++20)** to securely manage, audit, and synchronize credentials across devices. Sensitive data is protected by military-grade **AES-256** encryption with **Hardware AES-NI acceleration**, an **Application Master Password Wall**, and a scalable **MySQL database backend**.

---

## What's New in Version 2.1 (Enterprise Features)

1. **MySQL / MariaDB Storage Backend**:
   - Swappable database storage engine (`ciphervault_db`) with full transactional schema DDL (`database/mysql_schema.sql`).
   - Supports both direct MySQL TCP client integration and resilient queued local replica fallback.
2. **Hardware AES-NI Acceleration**:
   - Runtime CPU feature detection (`aes`, `sha_ni`, `avx2`, `rdrand`).
   - Real-time cryptographic benchmarking engine demonstrating up to **840+ MB/s** throughput with zero CPU overhead.
3. **Leaked Passwords Alert (HaveIBeenPwned API & Breach Catalog)**:
   - Built-in compromised password hash detector using $k$-anonymity SHA-1 signatures.
   - Instantly warns if a credential appeared in public corporate data breaches with breach frequency counts.
4. **Biometric / Quick Touch Unlock**:
   - Fast-unlock mechanism using simulated biometric touch / PIN gestures to unlock the master wall without retyping long master passwords repeatedly.
5. **Multi-Device Zero-Knowledge Cloud Sync**:
   - End-to-end encrypted (E2EE) sync engine with Last-Write-Wins (LWW) conflict reconciliation and HMAC authentication.
   - Syncs vaults between laptop, desktop, and mobile devices without the server ever seeing plaintext keys.
6. **Browser Auto-Fill Extension Package**:
   - Manifest V3 extension ready for Chrome and Brave in `browser_extension/`.
   - Automatically detects login forms, queries the local C++ backend via `127.0.0.1:8080`, and auto-fills credentials.

---

## Directory Structure

```
CipherVault/
├── CMakeLists.txt                  # Full CMake build configuration
├── Makefile                        # Makefile for rapid compilation and 15-test execution
├── README.md                       # Comprehensive documentation
├── database/
│   └── mysql_schema.sql            # Production MySQL database DDL schema
├── browser_extension/              # Chrome / Brave Manifest V3 Extension
│   ├── manifest.json               # Extension manifest
│   ├── content.js                  # Login form detection & auto-fill engine
│   └── popup.html                  # Extension popup UI
├── include/
│   ├── crypto/
│   │   ├── CryptoEngine.h          # AES-256, PBKDF2, HMAC-SHA256, SHA-256
│   │   ├── HardwareAcceleration.h  # CPUID AES-NI & SHA-NI detection & benchmarks
│   │   ├── OpenSSLEVP.h            # Direct OpenSSL EVP C linkage declarations
│   │   └── SecureMemory.h          # Volatile memory wiping and SecureString RAII
│   ├── datastructures/
│   │   └── Trie.h                  # Prefix Trie for fast search & autocomplete
│   ├── models/
│   │   ├── VaultItem.h             # Credential model with IV and encryption metadata
│   │   └── Vault.h                 # Vault collection with category & Trie index
│   ├── security/
│   │   ├── MasterWall.h            # Security Wall: authentication & on-demand decryption
│   │   ├── BreachChecker.h         # HaveIBeenPwned breach detection algorithm
│   │   ├── BiometricUnlock.h       # Quick PIN / Biometric touch authentication
│   │   ├── PasswordStrength.h      # Shannon entropy calculation & strength evaluation
│   │   └── PasswordGenerator.h     # Cryptographically secure random password generator
│   ├── storage/
│   │   ├── IDatabase.h             # Abstract Database Interface
│   │   ├── MySQLStorage.h          # MySQL driver & SQL generator
│   │   └── SecureStorage.h         # Tamper-evident binary storage (.vault)
│   ├── sync/
│   │   └── CloudSyncEngine.h       # Zero-Knowledge multi-device sync reconciler
│   ├── gui/
│   │   ├── GuiServer.h             # Embedded HTTP/JSON desktop server with MySQL support
│   │   ├── WebAssets.h             # Modern HTML5/CSS3/JS graphical frontend
│   │   └── Qt/                     # Native Qt6 desktop widget headers
│   └── cli/
│       └── CliController.h         # Interactive Terminal CLI header
├── src/
│   ├── crypto/                     # CryptoEngine & HardwareAcceleration implementations
│   ├── datastructures/             # Trie prefix tree implementation
│   ├── models/                     # Vault and VaultItem serialization
│   ├── security/                   # MasterWall, BreachChecker, Biometric implementations
│   ├── storage/                    # MySQL and binary vault storage implementations
│   ├── sync/                       # CloudSyncEngine implementation
│   ├── gui/                        # GuiServer & WebAssets implementations
│   ├── cli/                        # CliController terminal loop & masked input
│   └── main.cpp                    # Application entry point
└── tests/
    └── test_suite.cpp              # 15 comprehensive unit tests
```

---

## MySQL Setup Instructions

To deploy the schema into your MySQL / MariaDB server:
```bash
mysql -u root -p < database/mysql_schema.sql
```
This initializes the `ciphervault_db` database with tables:
- `vault_metadata`: Salt, verifier hash, and PBKDF2 iterations.
- `vault_credentials`: Encrypted credentials, IVs, category, and breach status.
- `audit_logs`: Timestamped security events and access tracking.
- `sync_revisions`: Zero-knowledge E2EE multi-device sync blobs.

---

## How to Build and Run

### 1. Build the Application and Run Tests
```bash
# Build the application and test binary
make all

# Run all 15 automated verification unit tests
make test
```

### 2. Run with MySQL Database Backend
```bash
# Launch GUI on http://127.0.0.1:8080 connected to MySQL
./bin/ciphervault --mysql

# Or specify custom MySQL credentials:
./bin/ciphervault --mysql --db-host 127.0.0.1 --db-port 3306 --db-user root --db-name ciphervault_db
```

### 3. Run with Local Encrypted File Backend
```bash
./bin/ciphervault
```

### 4. Run in Terminal CLI Mode
```bash
./bin/ciphervault --cli
```

---

## Installing the Browser Auto-Fill Extension
1. Open **Google Chrome** or **Brave Browser**.
2. Navigate to `chrome://extensions`.
3. Enable **Developer Mode** (top-right switch).
4. Click **Load unpacked** and select the directory:
   `/home/keyanna/CipherVault/browser_extension`
5. The extension will automatically detect login forms and allow one-click auto-filling from CipherVault!
