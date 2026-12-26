.PHONY: all format lint
all: format lint
format:
	xcrun swift-format format -i *.swift
lint:
	xcrun swift-format lint *.swift
