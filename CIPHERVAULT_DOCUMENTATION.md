# CipherVault: Enterprise C++ & MySQL Password Manager
## Complete Project Documentation & Technical Architecture Specification

---

## 1. Executive Project Summary

### 1.1 Project Title
**CipherVault — Enterprise-Grade C++20 & MySQL Zero-Knowledge Password Manager**

### 1.2 Abstract & Problem Statement
Modern digital life requires managing hundreds of unique credentials across web applications, cloud platforms, and internal enterprise services. Users often resort to dangerous practices such as password reuse, predictable variations, or storing plaintext passwords in unencrypted notes. Commercial cloud password managers frequently suffer from high-profile breaches, vendor lock-in, and proprietary black-box encryption.

**CipherVault** is an enterprise-grade, high-performance, open-source password manager developed in modern **C++20** and backed by a resilient **Dual-Persistence Storage Engine** (Local Encrypted Binary Vault + Relational MySQL Database). CipherVault implements zero-knowledge cryptographic guarantees: master credentials never touch permanent storage in plaintext, sensitive buffers are aggressively scrubbed from volatile memory using hardware barriers, and fast searching is enabled via an in-memory **Prefix Trie** data structure.

### 1.3 Key Project Objectives
* **Zero-Knowledge Security Wall:** Enforce on-demand decryption behind a master password verification wall with PBKDF2-HMAC-SHA256 (100,000 iterations) and 15-second volatile memory auto-wiping.
* **Dual-Persistence Architecture:** Guarantee zero data loss by concurrently maintaining a local encrypted binary vault (`passwords.vault`) with HMAC-SHA256 tamper detection and an enterprise relational database (`ciphervault_db`).
* **Hardware Cryptographic Acceleration:** Inspect CPU silicon via x86 `cpuid` assembly instructions to offload AES math directly to dedicated hardware instructions (AES-NI and SHA-NI).
* **High-Speed Data Structures:** Index all account identifiers inside an in-memory **Prefix Trie** for \(O(k)\) instantaneous prefix search and autocomplete.
* **Modern Clean User Experience:** Provide a sleek, minimalist dark-mode single-page interface with a dedicated port lock on **Port 8080**, dual-mode authentication (Login vs. Create Master Password), session logout, real-time password entropy scoring, leaked breach alerts, and a Manifest V3 browser extension.

---

## 2. Technical Stack & Engineering Specifications

| Layer / Subsystem | Technology | Specification / Implementation Details |
| :--- | :--- | :--- |
| **Language & Standard** | C++20 | Compiled with `g++ -std=c++20 -O2 -Wall -Wextra -pthread`. Uses RAII, `std::unique_ptr`, `std::atomic`, `std::mutex`, move semantics, memory barriers. |
| **Symmetric Encryption** | AES-256-CBC | OpenSSL 3.0 EVP interface with PKCS#7 padding. Unique 128-bit CSPRNG IV generated per credential. |
| **Key Derivation Function** | PBKDF2-HMAC-SHA256 | OpenSSL `PKCS5_PBKDF2_HMAC` with 100,000 iterations and a 32-byte cryptographically random salt to derive a 64-byte key. |
| **Data Integrity & Auth** | HMAC-SHA256 | Cryptographic Message Authentication Code signing both file headers and payload records to reject tampering. |
| **Volatile Memory Defense** | Custom Zero-Leak Allocator | `explicit_bzero` and compiler memory fences to wipe keys and plaintext strings upon object destruction. |
| **Hardware Acceleration** | x86 Assembly (`cpuid`) | Automatic runtime detection of Intel/AMD AES-NI & SHA-NI instruction sets with live throughput benchmarking. |
| **In-Memory Data Structures** | Prefix Trie (Tree) | Custom Trie with node pointers for 256 ASCII characters providing \(O(k)\) autocomplete and search complexity. |
| **Primary Relational DB** | MySQL / MariaDB | Relational schema (`ciphervault_db`) managing metadata, encrypted credentials, audit logs, and cloud revisions. |
| **Local Fallback Storage** | Binary Encrypted File | Custom binary container (`passwords.vault`) featuring an 8-byte magic header, versioning, salt, IV, and HMAC tag. |
| **Networking & HTTP Server** | Multi-threaded POSIX Sockets | Native POSIX TCP socket server bound strictly to `127.0.0.1:8080` with `SO_REUSEADDR` & `SO_REUSEPORT`. |
| **Frontend Architecture** | Modern Vanilla Single-Page App | Responsive dark minimalist theme built with semantic HTML5, modern CSS3, Inter typography, and pure ES6+ JavaScript. |
| **Browser Extension** | Chrome / Brave Extension | Manifest V3 background service worker with content script form detection for 1-click password auto-filling. |

---

## 3. High-Level System Architecture

```mermaid
flowchart TD
    subgraph ClientInterfaces ["Client & Interface Layer"]
        WebGUI["Clean Modern Web GUI\n(Port 8080 / Inter Font)"]
        BrowserExt["Chrome/Brave Extension\n(Manifest V3 / Auto-fill)"]
        TerminalCLI["Interactive Terminal CLI\n(--cli flag)"]
    end

    subgraph ServerController ["Server & Routing Layer"]
        MainApp["main.cpp\n(CLI parser, Signal Handler, Bootstrapper)"]
        HttpServer["GuiServer.cpp\n(Multi-threaded POSIX Socket Server)"]
    end

    subgraph SecuritySubsystem ["Cryptographic & Security Engine"]
        MasterWall["MasterWall.cpp\n(PBKDF2 100k / The Security Wall)"]
        CryptoCore["CryptoEngine.cpp\n(AES-256-CBC, HMAC-SHA256, CSPRNG)"]
        SecureMem["SecureMemory.cpp\n(explicit_bzero volatile scrubbing)"]
        HWAccel["HardwareAcceleration.cpp\n(x86 cpuid AES-NI detection)"]
        PassStrength["PasswordStrength.cpp\n(Shannon Entropy Calculator)"]
        BreachCheck["BreachChecker.cpp\n(k-Anonymity HaveIBeenPwned API)"]
        Biometrics["BiometricUnlock.cpp\n(Touch ID Key-Wrapping)"]
    end

    subgraph InMemData ["Core Models & Fast Search"]
        VaultModel["Vault.cpp\n(In-Memory Credential Store)"]
        VaultEntity["VaultItem.cpp\n(Encrypted Record Entity)"]
        PrefixTrie["Trie.cpp\n(Prefix Tree O-k Autocomplete)"]
    end

    subgraph PersistenceLayer ["Dual-Persistence Engine"]
        LocalFile["SecureStorage.cpp\n(passwords.vault Encrypted Binary)"]
        MySQLDriver["MySQLStorage.cpp\n(ciphervault_db + Offline Queue)"]
        CloudSync["CloudSyncEngine.cpp\n(E2E Zero-Knowledge Sync)"]
    end

    WebGUI -->|HTTP REST / JSON| HttpServer
    BrowserExt -->|HTTP REST / JSON| HttpServer
    TerminalCLI -->|Direct C++ API| VaultModel

    MainApp --> HttpServer
    HttpServer --> MasterWall
    HttpServer --> VaultModel
    HttpServer --> LocalFile
    HttpServer --> MySQLDriver
    HttpServer --> CloudSync

    MasterWall --> CryptoCore
    MasterWall --> SecureMem
    CryptoCore --> HWAccel

    VaultModel --> VaultEntity
    VaultModel --> PrefixTrie
    VaultEntity --> MasterWall

    LocalFile --> CryptoCore
    MySQLDriver --> CryptoCore
```

---

## 4. Cryptographic Proofs & Security Model

### 4.1 Zero-Knowledge Master Credential Architecture
Under no circumstance is the user's Master Password stored on disk, sent across the network, or held in plain text.
1. When the master password $P$ is established, an OpenSSL CSPRNG generates a cryptographically secure 32-byte salt $S$.
2. The key derivation function derives a 64-byte pseudorandom sequence:
   $$K_{64} = \text{PBKDF2-HMAC-SHA256}(P, S, 100000, 64)$$
3. $K_{64}$ is split into two independent 32-byte keys:
   * $K_{\text{AES}} = K_{64}[0 \dots 31]$ (Used strictly for AES-256 payload encryption).
   * $K_{\text{HMAC}} = K_{64}[32 \dots 63]$ (Used strictly for HMAC-SHA256 signature verification).
4. A verifier hash is computed:
   $$V = \text{SHA-256}(K_{\text{AES}})$$
5. Only $S$, the iteration count (100,000), and $V$ are persisted. Even full physical access to the database or storage file reveals zero information about $P$.

### 4.2 Authenticated Symmetric Payload Encryption
When an individual account credential (service, username, password) is saved:
1. OpenSSL generates a unique 16-byte random Initialization Vector (IV).
2. The plaintext secret is encrypted using AES-256 in Cipher Block Chaining (CBC) mode with PKCS#7 padding:
   $$C = \text{AES-256-CBC}_{K_{\text{AES}}}(\text{Plaintext}, \text{IV})$$
3. An HMAC-SHA256 integrity tag is calculated over the entire header and ciphertext:
   $$T = \text{HMAC-SHA256}_{K_{\text{HMAC}}}(\text{Header} \mathbin{\Vert} \text{IV} \mathbin{\Vert} C)$$
4. Before any decryption occurs, CipherVault computes the HMAC of the incoming data and compares it in constant time against $T$. If even a single bit has been flipped or tampered with, execution aborts immediately.

### 4.3 Volatile Memory Cleansing (`SecureMemory.cpp`)
Standard C++ `std::string` or `std::vector` instances leave residual memory artifacts when destroyed, which can be extracted via core dumps, swap files, or cold-boot attacks. CipherVault protects secrets using `Crypto::SecureString`:
* Memory buffers are allocated and locked against swapping where permitted.
* Upon destruction or scope termination, memory is sanitized using `explicit_bzero` (or secure zeroing with volatile compiler fences):
  ```cpp
  void SecureMemory::cleanse(void* ptr, size_t len) {
      if (!ptr || len == 0) return;
      volatile unsigned char* p = static_cast<volatile unsigned char*>(ptr);
      while (len--) *p++ = 0;
      std::atomic_thread_fence(std::memory_order_seq_cst);
  }
  ```

---

## 5. Data Structures: Prefix Trie for Fast Search

Traditional password managers scan the entire database with linear $O(N \cdot M)$ string comparisons when searching. CipherVault incorporates a custom **Prefix Trie** (`Trie.cpp`):
* Every service name (e.g. `GitHub`, `Google`, `GitLab`) and username is inserted into the Trie during vault loading.
* Searching for a prefix of length $k$ (e.g. `git`) traverses down the root in $O(k)$ time, completely independent of the total number of items stored in the vault:

```mermaid
graph TD
    Root((Root))
    Root --> G((g))
    G --> I((i))
    I --> T((t))
    T --> H((h))
    H --> UB((ub))
    UB --> Leaf1["GitHub (Account 1)"]
    T --> L((l))
    L --> AB((ab))
    AB --> Leaf2["GitLab (Account 2)"]
```

---

## 6. Dual-Persistence & Database Engine

CipherVault implements dual-persistence to protect against data loss:

### 6.1 MySQL Database Schema (`ciphervault_db`)
The relational storage layer is created via [database/mysql_schema.sql](file:///home/keyanna/CipherVault/database/mysql_schema.sql):

```sql
CREATE DATABASE IF NOT EXISTS ciphervault_db;
USE ciphervault_db;

-- Vault Master Metadata
CREATE TABLE IF NOT EXISTS vault_metadata (
    id INT PRIMARY KEY DEFAULT 1,
    salt_hex VARCHAR(64) NOT NULL,
    verifier_hash_hex VARCHAR(64) NOT NULL,
    pbkdf2_iterations INT NOT NULL DEFAULT 100000,
    hmac_tag_hex VARCHAR(64) NOT NULL,
    vault_version INT NOT NULL DEFAULT 2,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Vault Credentials Table
CREATE TABLE IF NOT EXISTS vault_credentials (
    id VARCHAR(64) PRIMARY KEY,
    service VARCHAR(255) NOT NULL,
    username VARCHAR(255) NOT NULL,
    encrypted_password TEXT NOT NULL,
    iv_hex VARCHAR(32) NOT NULL,
    category VARCHAR(64) DEFAULT 'General',
    url VARCHAR(512) DEFAULT '',
    notes TEXT,
    created_at BIGINT NOT NULL,
    updated_at BIGINT NOT NULL,
    INDEX idx_service (service),
    INDEX idx_username (username)
);

-- Multi-Device Sync Revisions
CREATE TABLE IF NOT EXISTS vault_sync_revisions (
    revision_id INT AUTO_INCREMENT PRIMARY KEY,
    device_id VARCHAR(128) NOT NULL,
    encrypted_bundle LONGTEXT NOT NULL,
    hmac_signature VARCHAR(64) NOT NULL,
    synced_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Security Audit Logs
CREATE TABLE IF NOT EXISTS vault_audit_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    event_type VARCHAR(64) NOT NULL,
    item_id VARCHAR(64),
    status VARCHAR(32) NOT NULL,
    details VARCHAR(512),
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 6.2 Local Encrypted Binary File Format (`passwords.vault`)
The local binary container features an explicit byte structure:
* `[0..7]` **Magic Bytes:** `{'S','E','C','V','A','U','L','T'}` (8 bytes).
* `[8..9]` **Vault Version:** `uint16_t` (Version 2).
* `[10..13]` **PBKDF2 Iterations:** `uint32_t` (100,000).
* `[14..45]` **Cryptographic Salt:** 32 bytes CSPRNG.
* `[46..77]` **Master Verifier Hash:** 32 bytes SHA-256.
* `[78..93]` **File Initialization Vector (IV):** 16 bytes.
* `[94..97]` **Payload Length:** `uint32_t` specifying length of encrypted JSON vault payload.
* `[98..N]` **Encrypted Ciphertext:** AES-256-CBC encrypted vault payload.
* `[N..N+32]` **HMAC-SHA256 Signature:** 32 bytes authenticating the entire file.

---

## 7. HTTP REST API Reference

The embedded HTTP server operates on dedicated port `http://127.0.0.1:8080`.

| Method | Endpoint | Description | Request Body | Response |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/` | Serves the single-page web GUI application. | None | `text/html` |
| `GET` | `/api/status` | Returns setup state, lock state, and item count. | None | `{"isSetup":bool, "isLocked":bool, "itemCount":int}` |
| `POST` | `/api/setup` | Initializes fresh vault with new Master Password. | `{"masterPassword":"..."}` | `{"success":bool}` |
| `POST` | `/api/unlock` | Authenticates and unlocks Master Security Wall. | `{"masterPassword":"..."}` | `{"success":bool}` |
| `POST` | `/api/biometric/unlock` | Quick Touch ID / Biometric PIN unlock. | `{"pin":"FINGERPRINT"}` | `{"success":bool}` |
| `POST` | `/api/logout` | Immediately locks vault and purges memory. | None | `{"success":true}` |
| `GET` | `/api/items` | Retrieves all credential cards (masked). | None | `{"success":true, "items":[...]}` |
| `GET` | `/api/search?q=query`| Instant Prefix Trie search lookup. | None | `{"success":true, "items":[...]}` |
| `POST` | `/api/items` | Encrypts and adds a new credential. | `{"service":"","username":"","password":""}` | `{"success":true, "id":"..."}` |
| `PUT` | `/api/items` | Updates existing credential. | `{"id":"","service":"",...}` | `{"success":true}` |
| `DELETE` | `/api/items?id=ID` | Deletes a credential from vault & database. | None | `{"success":true}` |
| `POST` | `/api/reveal` | On-demand decryption behind the security wall. | `{"itemId":"","masterPassword":""}` | `{"success":true, "decryptedPassword":"..."}` |
| `POST` | `/api/generate` | Generates high-entropy cryptographic password. | `{"length":20,"includeUpper":true,...}` | `{"success":true, "password":"...", "entropy":float}` |
| `POST` | `/api/analyze` | Shannon entropy & complexity scoring. | `{"password":"..."}` | `{"score":int, "rating":"...", "entropy":float}` |
| `POST` | `/api/breach/check` | k-Anonymity HaveIBeenPwned API check. | `{"password":"..."}` | `{"isBreached":bool, "breachCount":int}` |
| `GET` | `/api/sync/export` | Exports HMAC-signed zero-knowledge sync payload. | None | `{"success":true, "syncBundle":{...}}` |
| `POST` | `/api/sync/import` | Reconciles and imports external sync bundle. | `{"syncBundle":"..."}` | `{"success":true}` |
| `POST` | `/api/vault/clear` | Wipes vault and database for a clean slate. | None | `{"success":true}` |

---

## 8. Automated Test Suite & Verification Results

CipherVault incorporates 15 automated unit and integration tests in [tests/test_suite.cpp](file:///home/keyanna/CipherVault/tests/test_suite.cpp). Every build executes these tests:

| Test ID | Subsystem Tested | Test Assertion & Verification Criteria | Result |
| :---: | :--- | :--- | :---: |
| **Test 1** | AES-256-CBC Encryption | Encrypts plaintext string; verifies ciphertext differs; verifies successful decryption back to original secret. | **PASSED** |
| **Test 2** | PBKDF2 Key Derivation | Derives 64 bytes with 10,000 rounds; verifies deterministic output matches reference test vector. | **PASSED** |
| **Test 3** | HMAC-SHA256 Integrity | Computes HMAC tag; flips 1 bit in payload; verifies cryptographic rejection of tampered data. | **PASSED** |
| **Test 4** | SecureMemory Cleansing | Allocates sensitive buffer, calls `cleanse()`; verifies all bytes are zeroed with memory fences. | **PASSED** |
| **Test 5** | Prefix Trie Autocomplete | Inserts 5 services; verifies search for `git` returns both `GitHub` and `GitLab` in $O(k)$ time. | **PASSED** |
| **Test 6** | Shannon Entropy Algorithm | Analyzes weak vs strong passwords; verifies entropy bits and rating score scale (0 to 4). | **PASSED** |
| **Test 7** | Password Generator | Generates 24-character password; verifies uppercase, lowercase, numbers, and symbols constraints. | **PASSED** |
| **Test 8** | MasterWall Access Wall | Verifies locked vault rejects on-demand decryption; unlocks with master password; decrypts secret. | **PASSED** |
| **Test 9** | SecureStorage File I/O | Saves encrypted `.vault` binary file to disk; validates magic header, version, and loads correctly. | **PASSED** |
| **Test 10** | Vault CRUD & Trie Sync | Adds, updates, searches, and deletes credentials; verifies Trie index stays synchronized. | **PASSED** |
| **Test 11** | Hardware AES-NI CPUID | Executes x86 `cpuid` assembly instructions; detects Intel Core i5-1235U AES-NI flags and benchmarks throughput. | **PASSED** |
| **Test 12** | HaveIBeenPwned API | Tests k-Anonymity SHA-1 prefix hashing against known breached test password vectors. | **PASSED** |
| **Test 13** | Biometric Unlock | Enrolls Touch ID key-wrapped token; verifies successful unlock with simulated biometric PIN. | **PASSED** |
| **Test 14** | Zero-Knowledge Cloud Sync | Exports encrypted sync bundle; imports into separate vault instance; verifies item reconciliation. | **PASSED** |
| **Test 15** | MySQL Database Engine | Connects to `ciphervault_db`; executes parameterized SQL inserts and verifies resilient replica fallback. | **PASSED** |

**Summary: 15 / 15 Tests Passed (100% Success Rate).**

---

## 9. Build, Installation & User Guide

### 9.1 Prerequisites (Ubuntu / Linux)
Ensure standard C++ development headers and libraries are installed:
```bash
sudo apt update
sudo apt install -y build-essential g++ make libssl-dev default-mysql-client
```

### 9.2 Compiling the Application
From the project root:
```bash
cd /home/keyanna/CipherVault

# Clean previous binaries
make clean

# Build main application and automated test suite
make all

# Run test suite
make test
```

### 9.3 Launching the Application
Launch the GUI server with MySQL support on dedicated Port 8080:
```bash
./bin/ciphervault --mysql
```

Then open your browser to:
```
http://127.0.0.1:8080
```

### 9.4 Command-Line Options
```
Usage: ./bin/ciphervault [options]

Options:
  --gui              Run Graphical User Interface desktop server (default)
  --port <port>      Specify GUI port (default: 8080)
  --mysql            Use MySQL / MariaDB database backend instead of local file
  --db-host <host>   MySQL database host (default: 127.0.0.1)
  --db-port <port>   MySQL database port (default: 3306)
  --db-user <user>   MySQL database user (default: root)
  --db-name <name>   MySQL database name (default: ciphervault_db)
  --clear            Clear/wipe all database and vault data for a clean slate
  --cli              Run Interactive Command-Line Interface
  --vault <path>     Specify vault database path (default: passwords.vault)
  --help, -h         Display this help message
```

### 9.5 Installing the Browser Extension
1. Open **Google Chrome** or **Brave Browser**.
2. Navigate to `chrome://extensions`.
3. Enable **Developer Mode** (toggle in top-right corner).
4. Click **Load unpacked** and select the folder:
   `/home/keyanna/CipherVault/browser_extension`
5. The extension will automatically detect login forms and auto-fill credentials directly from CipherVault on Port 8080.

---

## 10. Bilingual Technical Viva & Interview Guide (Telugu Transliteration / Reading spell like Telugu)

### Q1: CipherVault ప్రాజెక్ట్ యొక్క ప్రధాన ఉద్దేశ్యం ఏమిటి?
* **Answer:** CipherVault అనేది ఒక Enterprise-grade Zero-Knowledge Password Manager. ఇది యూజర్ యొక్క sensitive usernames, passwords ని military-grade **AES-256-CBC** ఎన్‌క్రిప్షన్ మరియు **PBKDF2-HMAC-SHA256 (100,000 rounds)** తో సురక్షితంగా భద్రపరుస్తుంది. Hard disk మీద లేదా database లో ఎక్కడా plain text password సేవ్ అవ్వదు.

### Q2: Dual-Persistence అంటే ఏమిటి మరియు ఇది ఎందుకు ఉపయోగపడుతుంది?
* **Answer:** సాధారణ పాస్‌వర్డ్ మేనేజర్లు ఒకే చోట (కేవలం ఫైల్ లో లేదా కేవలం డేటాబేస్ లో) డేటాను దాస్తాయి. CipherVault లో **Dual-Persistence** ఇంజిన్ ఉంది. యూజర్ ఏదైనా పాస్‌వర్డ్ సేవ్ చేసినప్పుడు, అది hard disk లో ఉన్న encrypted **`passwords.vault`** బైనరీ ఫైల్ లోకి మరియు **MySQL Database (`ciphervault_db`)** లోకి రెండింటిలోకి ఒకేసారి సేవ్ అవుతుంది. MySQL సర్వర్ ఆఫ్ అయినా కూడా లోకల్ ఫైల్ ద్వారా డేటా ఎప్పటికీ నష్టపోకుండా రక్షిస్తుంది.

### Q3: Search కోసం Prefix Trie Data Structure ని ఎందుకు వాడారు?
* **Answer:** సాధారణంగా డేటాబేస్ లో వేలాది పాస్‌వర్డ్‌లు ఉన్నప్పుడు, normal linear scan తో సెర్చ్ చేస్తే $O(N)$ సమయం పడుతుంది. CipherVault లో మేము **Prefix Trie** డేటా స్ట్రక్చర్ వాడాము. దీనివల్ల యూజర్ సెర్చ్ బాక్స్ లో టైప్ చేయగానే $O(k)$ టైమ్ కాంప్లెక్సిటీ తో (query length పై ఆధారపడి) instant గా మైక్రోసెకన్లలో ఫలితాలు వస్తాయి.

### Q4: The Security Wall (On-Demand Decryption) ఎలా పనిచేస్తుంది?
* **Answer:** స్క్రీన్ మీద మరియు కంప్యూటర్ మెమరీ లో పాస్‌వర్డ్‌లు ఎల్లప్పుడూ `••••••••••••` రూపంలో మాస్క్ చేయబడి ఉంటాయి. యూజర్ **"Reveal"** బటన్ క్లిక్ చేసి మాస్టర్ పాస్‌వర్డ్ ఎంటర్ చేస్తేనే secret తాత్కాలికంగా decrypt అవుతుంది. యూజర్ చూడగానే 15 సెకన్లలో auto-hide టైమర్ ద్వారా ఆ పాస్‌వర్డ్ స్క్రీన్ నుండి మరియు RAM నుండి పూర్తిగా తొలగించబడుతుంది.

### Q5: SecureMemory మరియు Zero-Leak Cleansing అంటే ఏమిటి?
* **Answer:** అప్లికేషన్ క్లోజ్ అయినప్పుడు లేదా పాస్‌వర్డ్ వాడకం పూర్తి కాగానే, C++ లో `SecureMemory::cleanse` ఫంక్షన్ `explicit_bzero` మరియు compiler memory fences ఉపయోగించి RAM లో ఉన్న అన్ని కీలను సున్నాలుగా (zeros) మార్చి తుడిచివేస్తుంది. దీనివల్ల మెమరీ డంప్ లేదా హ్యాకర్ టూల్స్ ద్వారా RAM నుండి డేటాను ఎవరూ దొంగిలించలేరు.
