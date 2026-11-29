#!/bin/sh
set -e

echo "=== [ci_post_clone.sh] Starting Xcode Cloud setup ==="
REPO_DIR="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$REPO_DIR"

echo "Repository directory: $(pwd)"

PLIST_PATH="$REPO_DIR/SiteFlowAI/Resources/GoogleService-Info.plist"
if [ -n "${GOOGLE_SERVICE_INFO_PLIST_BASE64:-}" ]; then
    echo "Decoding GoogleService-Info.plist from GOOGLE_SERVICE_INFO_PLIST_BASE64..."
    mkdir -p "$(dirname "$PLIST_PATH")"
    printf '%s' "$GOOGLE_SERVICE_INFO_PLIST_BASE64" | tr -d '[:space:]' | base64 --decode > "$PLIST_PATH"
    plutil -lint "$PLIST_PATH"
elif [ ! -f "$PLIST_PATH" ]; then
    echo "ERROR: GoogleService-Info.plist missing and GOOGLE_SERVICE_INFO_PLIST_BASE64 is not set."
    exit 1
fi

RESOLVE_DIR="/tmp/spm_resolver"
rm -rf "$RESOLVE_DIR"
mkdir -p "$RESOLVE_DIR"
cd "$RESOLVE_DIR"

cat << 'EOF' > Package.swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SPMResolver",
    platforms: [.iOS(.v18)],
    dependencies: [
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", exact: "13.2.0")
    ],
    targets: [
        .target(name: "SPMResolver", dependencies: [
            .product(name: "FirebaseAILogic", package: "firebase-ios-sdk"),
            .product(name: "FirebaseFirestore", package: "firebase-ios-sdk"),
            .product(name: "FirebaseAuth", package: "firebase-ios-sdk"),
            .product(name: "FirebaseAppCheck", package: "firebase-ios-sdk"),
            .product(name: "FirebaseCore", package: "firebase-ios-sdk")
        ])
    ]
)
EOF

echo "Resolving full dependency graph using Xcode 27.2 native Swift toolchain..."
swift package resolve

if [ -f Package.resolved ]; then
    echo "Successfully generated Package.resolved. Injecting originHash and updating workspace..."
    python3 -c "
import json
with open('Package.resolved', 'r') as f:
    data = json.load(f)
data['originHash'] = 'a1569f9895aa2be8e24832f98525d5da4eb90b5d158a82691c15b47eb72a13d7'
out_path = '$REPO_DIR/SiteFlowAI.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved'
with open(out_path, 'w') as f:
    json.dump(data, f, indent=2)
"
    echo "=== Updated Package.resolved written to workspace ==="
else
    echo "ERROR: Package.resolved was not produced by swift package resolve"
    exit 1
fi

echo "=== [ci_post_clone.sh] Setup complete ==="
