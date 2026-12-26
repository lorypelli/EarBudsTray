.PHONY: all setup generate format lint
all: setup generate format lint
setup:
	@brew bundle --no-upgrade
generate:
	@VERSION=$$(date +%Y.%-m.%-d) XCODE_VERSION=$$(xcodebuild -version | awk 'NR==1{print $$2}') xcodegen
format:
	@xcrun swift-format format -i *.swift
lint:
	@xcrun swift-format lint *.swift
