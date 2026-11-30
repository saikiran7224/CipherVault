CXX = g++
CXXFLAGS = -std=c++20 -Wall -Wextra -O2 -Iinclude -pthread
LDFLAGS = /usr/lib/x86_64-linux-gnu/libcrypto.so.3

SRC_COMMON = \
	src/crypto/SecureMemory.cpp \
	src/crypto/CryptoEngine.cpp \
	src/crypto/HardwareAcceleration.cpp \
	src/datastructures/Trie.cpp \
	src/models/VaultItem.cpp \
	src/models/Vault.cpp \
	src/security/PasswordStrength.cpp \
	src/security/PasswordGenerator.cpp \
	src/security/MasterWall.cpp \
	src/security/BreachChecker.cpp \
	src/security/BiometricUnlock.cpp \
	src/sync/CloudSyncEngine.cpp \
	src/storage/SecureStorage.cpp \
	src/storage/MySQLStorage.cpp

SRC_APP = $(SRC_COMMON) \
	src/gui/WebAssets.cpp \
	src/gui/GuiServer.cpp \
	src/cli/CliController.cpp \
	src/main.cpp

SRC_TEST = $(SRC_COMMON) \
	tests/test_suite.cpp

BIN_DIR = bin
TARGET = $(BIN_DIR)/ciphervault
TEST_TARGET = $(BIN_DIR)/ciphervault_tests

.PHONY: all clean test run run-cli run-mysql

all: $(TARGET) $(TEST_TARGET)

$(BIN_DIR):
	mkdir -p $(BIN_DIR)

$(TARGET): $(SRC_APP) | $(BIN_DIR)
	@echo "[Compiling CipherVault Enterprise Application...]"
	$(CXX) $(CXXFLAGS) $(SRC_APP) $(LDFLAGS) -o $(TARGET)
	@echo "[Build Complete]: $(TARGET)"

$(TEST_TARGET): $(SRC_TEST) | $(BIN_DIR)
	@echo "[Compiling Extended Test Suite...]"
	$(CXX) $(CXXFLAGS) $(SRC_TEST) $(LDFLAGS) -o $(TEST_TARGET)
	@echo "[Build Complete]: $(TEST_TARGET)"

test: $(TEST_TARGET)
	@echo "[Executing Extended Test Suite...]"
	./$(TEST_TARGET)

run: $(TARGET)
	./$(TARGET)

run-mysql: $(TARGET)
	./$(TARGET) --mysql

run-cli: $(TARGET)
	./$(TARGET) --cli

clean:
	rm -rf $(BIN_DIR) *.vault *.vault.tmp unit_test_vault.vault
