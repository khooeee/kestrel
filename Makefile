.PHONY: xcodegen check run install-models install-eth install-mpii

install-models:
	uv run tools/face-models/install.py

install-eth install-mpii:
	uv run tools/face-models/install.py --model $(@:install-%=%)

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
