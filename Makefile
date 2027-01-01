.PHONY: all setup secrets-team generate format lint secrets secrets-debug secrets-tap simpleble android android-release
-include .env
export DEVELOPMENT_TEAM
export VERSION = $(shell date +%Y.%-m.%-d)
export BUILD_NUMBER = $(shell date +%Y%m%d)
export XCODE_VERSION = $(shell xcrun --show-sdk-version)
all: setup secrets-team generate format lint secrets secrets-debug secrets-tap
setup:
	@brew bundle --no-upgrade
secrets-team:
	@bash ./scripts/secrets-team.sh
generate:
	@xcodegen
format:
	@swift-format format -i -r .
	@ktfmt --kotlinlang-style Android
	@biome format --write .
lint:
	@swift-format lint -r .
	@biome lint .
simpleble:
	@bash ./scripts/simpleble.sh
android android-release: export ANDROID_HOME = $(HOME)/Library/Android/sdk
android: simpleble
	@gradle -p Android assembleDebug
android-release: simpleble
	@gradle -p Android assembleRelease --no-build-cache
secrets:
	@bash ./scripts/secrets.sh
secrets-debug:
	@bash ./scripts/secrets-debug.sh
secrets-tap:
	@bash ./scripts/secrets-tap.sh
