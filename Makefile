.PHONY: xcodegen check run

xcodegen:
	xcodegen generate

check:
	scripts/check.sh

# Builds a signed Debug app and opens it. Set your team in App/Config/Local.xcconfig first.
run:
	xcodegen generate --quiet
	xcodebuild -project Kestrel.xcodeproj -scheme Kestrel -configuration Debug \
		-derivedDataPath build/DerivedData -quiet build
	open build/DerivedData/Build/Products/Debug/Kestrel.app
