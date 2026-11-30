cmake_minimum_required(VERSION 3.16)
project(CipherVault VERSION 2.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Include directories
include_directories(include)

# Find OpenSSL crypto library
find_library(CRYPTO_LIB NAMES crypto libcrypto.so.3 PATHS /usr/lib/x86_64-linux-gnu /usr/lib /usr/local/lib)
if (NOT CRYPTO_LIB)
    set(CRYPTO_LIB "/usr/lib/x86_64-linux-gnu/libcrypto.so.3")
endif()

# Core sources
set(COMMON_SOURCES
    src/crypto/SecureMemory.cpp
    src/crypto/CryptoEngine.cpp
    src/crypto/HardwareAcceleration.cpp
    src/datastructures/Trie.cpp
    src/models/VaultItem.cpp
    src/models/Vault.cpp
    src/security/PasswordStrength.cpp
    src/security/PasswordGenerator.cpp
    src/security/MasterWall.cpp
    src/security/BreachChecker.cpp
    src/security/BiometricUnlock.cpp
    src/sync/CloudSyncEngine.cpp
    src/storage/SecureStorage.cpp
    src/storage/MySQLStorage.cpp
)

# Main Application Executable (GUI Desktop Server + MySQL + CLI)
add_executable(ciphervault
    ${COMMON_SOURCES}
    src/gui/WebAssets.cpp
    src/gui/GuiServer.cpp
    src/cli/CliController.cpp
    src/main.cpp
)
target_link_libraries(ciphervault PRIVATE ${CRYPTO_LIB} pthread)

# Extended Test Suite Executable
add_executable(ciphervault_tests
    ${COMMON_SOURCES}
    tests/test_suite.cpp
)
target_link_libraries(ciphervault_tests PRIVATE ${CRYPTO_LIB} pthread)

# Optional Native Qt6 Build Target
find_package(Qt6 COMPONENTS Widgets QUIET)
if (Qt6_FOUND)
    message(STATUS "Qt6 found - building native Qt desktop GUI target 'ciphervault_qt'")
    set(CMAKE_AUTOMOC ON)
    set(CMAKE_AUTORCC ON)
    set(CMAKE_AUTOUIC ON)

    add_executable(ciphervault_qt
        ${COMMON_SOURCES}
        src/gui/Qt/MainWindow.cpp
        src/gui/Qt/LoginDialog.cpp
        src/gui/Qt/AddEditDialog.cpp
        src/gui/Qt/main_qt.cpp
    )
    target_link_libraries(ciphervault_qt PRIVATE Qt6::Widgets ${CRYPTO_LIB} pthread)
endif()
