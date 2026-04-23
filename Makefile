#
# Carms Word Search Makefile
# ─────────────────────────────────────────────────────────────────
# Quick reference:
#   make                   → show help
#   make gen               → regenerate CarmsWordSearch.xcodeproj via XcodeGen
#   make build             → debug build for simulator
#   make test              → run the XCTest suite
#   make run               → build, install, and launch on the booted simulator
#   make icons             → regenerate app-icon PNGs from the Pillow script
#   make clean             → remove build artefacts (xcodeproj, build/, DerivedData)
#   make release-ios       → archive + upload to TestFlight (invokes release-ios.sh)
#   make tag               → git tag with the current CFBundleShortVersionString
#

SHELL := /bin/bash
.SILENT:

# ── Project constants ────────────────────────────────────────────
PROJECT       := CarmsWordSearch.xcodeproj
SCHEME        := CarmsWordSearch
INFO_PLIST    := CarmsWordSearch/Resources/Info.plist
BUNDLE_ID     := com.rlemmon.CarmsWordSearch
IPAD_SIM      := iPad Pro 11-inch (M5)
DEVICE_ID     := D3A4A5BE-92F9-47EA-BFE9-8430AEEA7A58

DEST := platform=iOS Simulator,name=$(IPAD_SIM)

.PHONY: help gen build test run icons clean release-ios tag

## Show this help message
help:
	awk '/^## /{desc=substr($$0,4); next} /^[a-z][a-z-]*:/{printf "  \033[36m%-14s\033[0m %s\n", substr($$1,1,length($$1)-1), desc} {desc=""}' Makefile

## Regenerate the Xcode project from project.yml
gen:
	xcodegen generate

## Debug build for the iPad simulator
build: gen
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
		-destination 'id=$(DEVICE_ID)' -configuration Debug -quiet build

## Run the XCTest suite on the iPad simulator
test: gen
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
		-destination 'id=$(DEVICE_ID)' test 2>&1 \
		| grep -E "(Executed|SUCCEEDED|FAILED|error:)" | tail -10

## Build, install, and launch on the booted iPad simulator
run: build
	APP=$$(xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
		-destination 'id=$(DEVICE_ID)' -configuration Debug \
		-showBuildSettings build 2>/dev/null \
		| awk -F= '/BUILT_PRODUCTS_DIR/{gsub(/^ +| +$$/,"",$$2); print $$2; exit}')/CarmsWordSearch.app; \
	xcrun simctl terminate $(DEVICE_ID) $(BUNDLE_ID) >/dev/null 2>&1 || true; \
	xcrun simctl install $(DEVICE_ID) "$$APP"; \
	xcrun simctl launch $(DEVICE_ID) $(BUNDLE_ID)

## Regenerate the app-icon PNGs (requires Python + Pillow)
icons:
	python3 tools/generate_app_icon.py

## Remove build artefacts and the generated Xcode project
clean:
	rm -rf build/ CarmsWordSearch.xcodeproj \
		~/Library/Developer/Xcode/DerivedData/CarmsWordSearch-*

## Archive + export + upload to TestFlight (invokes release-ios.sh)
release-ios:
	./release-ios.sh

## Tag the current commit with the marketing version (v<CFBundleShortVersionString>)
tag:
	VERSION=$$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" $(INFO_PLIST)); \
	BUILD=$$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" $(INFO_PLIST)); \
	echo "Tagging v$$VERSION (build $$BUILD)..."; \
	git tag -a "v$$VERSION" -m "v$$VERSION (build $$BUILD)"; \
	echo "Tag created. Push with: git push --tags"
