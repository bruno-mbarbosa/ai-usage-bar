APP_NAME := AI Usage
BUILD_DIR := build/macos/Build/Products/Release
BUILD_APP := $(BUILD_DIR)/$(APP_NAME).app
INSTALL_APP := /Applications/$(APP_NAME).app
VERSION := $(shell sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
ARCHIVE := AI-Usage-$(VERSION)-arm64
DMG_STAGING := build/dmg
DMG_BACKGROUND := design/dmg-background.tiff

.PHONY: app build dmg dmg-background package

# Xcode does not re-sign an existing bundle when only the Dart code changed,
# which leaves a broken signature that macOS reports as "damaged".
app:
	rm -rf "$(BUILD_APP)"
	flutter build macos --release
	codesign --verify --deep --strict "$(BUILD_APP)"

build: app
	rm -rf "$(INSTALL_APP)"
	ditto "$(BUILD_APP)" "$(INSTALL_APP)"
	open "$(INSTALL_APP)"

# Needs `brew install create-dmg`. Finder arranges the window, so macOS asks
# once to let the terminal control Finder.
dmg: app
	rm -rf "$(DMG_STAGING)" "$(ARCHIVE).dmg"
	mkdir -p "$(DMG_STAGING)"
	ditto "$(BUILD_APP)" "$(DMG_STAGING)/$(APP_NAME).app"
	create-dmg \
		--volname "$(APP_NAME)" \
		--volicon "$(BUILD_APP)/Contents/Resources/AppIcon.icns" \
		--background "$(DMG_BACKGROUND)" \
		--window-pos 200 120 \
		--window-size 640 400 \
		--icon-size 128 \
		--icon "$(APP_NAME).app" 170 180 \
		--hide-extension "$(APP_NAME).app" \
		--app-drop-link 470 180 \
		--format ULFO \
		--hdiutil-quiet \
		"$(ARCHIVE).dmg" "$(DMG_STAGING)"

dmg-background:
	swift design/render-dmg-background.swift design/dmg-background.svg "$(DMG_BACKGROUND)"

package: dmg
	rm -f "$(ARCHIVE).zip" "$(ARCHIVE).tar.gz"
	ditto -c -k --keepParent "$(BUILD_APP)" "$(ARCHIVE).zip"
	tar -czf "$(ARCHIVE).tar.gz" -C "$(BUILD_DIR)" "$(APP_NAME).app"
