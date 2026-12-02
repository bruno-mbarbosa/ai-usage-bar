APP_NAME := AI Usage
BUILD_APP := build/macos/Build/Products/Release/$(APP_NAME).app
INSTALL_APP := /Applications/$(APP_NAME).app

.PHONY: build

build:
	flutter build macos --release
	rm -rf "$(INSTALL_APP)"
	ditto "$(BUILD_APP)" "$(INSTALL_APP)"
	open "$(INSTALL_APP)"
