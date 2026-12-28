.PHONY: all setup generate format lint secrets secrets-debug secrets-tap
all: setup generate format lint secrets secrets-debug secrets-tap
setup:
	@brew bundle --no-upgrade
generate:
	@VERSION=$$(date +%Y.%-m.%-d) XCODE_VERSION=$$(xcodebuild -version | awk 'NR==1{print $$2}') xcodegen
format:
	@xcrun swift-format format -i *.swift
lint:
	@xcrun swift-format lint *.swift
secrets:
	@bash ./scripts/secrets.sh
secrets-debug:
	@bash ./scripts/secrets-debug.sh
secrets-tap:
	@bash ./scripts/secrets-tap.sh
