.PHONY: all setup secrets-team generate format lint secrets secrets-debug secrets-tap
all: setup secrets-team generate format lint secrets secrets-debug secrets-tap
setup:
	@brew bundle --no-upgrade
secrets-team:
	@bash ./scripts/secrets-team.sh
generate:
	@VERSION=$$(date +%Y.%-m.%-d) XCODE_VERSION=$$(xcodebuild -version | awk 'NR==1{print $$2}') DEVELOPMENT_TEAM=$$(sed -n 's/^DEVELOPMENT_TEAM=//p' .env 2> /dev/null) xcodegen
format:
	@xcrun swift-format format -i -r Core Mac Mobile Views
lint:
	@xcrun swift-format lint -r Core Mac Mobile Views
secrets:
	@bash ./scripts/secrets.sh
secrets-debug:
	@bash ./scripts/secrets-debug.sh
secrets-tap:
	@bash ./scripts/secrets-tap.sh
