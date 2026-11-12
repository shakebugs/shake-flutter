#!/bin/sh
# Uploads the dSYM of the app and its Dart symbols (if you build with --split-debug-info=build/symbols) to Shake.
#
# Add a Run Script build phase to your Runner target, as the last phase, with this script:
#
#   /bin/sh "$SRCROOT/.symlinks/plugins/shake_flutter/ios/upload-debug-files.sh"
#
# and this Input File (it makes Xcode run the phase after the dSYM is written):
#
#   $(DWARF_DSYM_FOLDER_PATH)/$(DWARF_DSYM_FILE_NAME)/Contents/Resources/DWARF/$(EXECUTABLE_NAME)
#
# Does nothing for builds that are not archives (`flutter build ipa` or Product > Archive), or without the api key of
# your iOS app in SHAKE_API_KEY_IOS (or SHAKE_API_KEY). A failed upload only prints a message, set
# SHAKE_FAIL_BUILD_ON_ERROR=1 to fail the build instead. Other environment variables: SHAKE_APP_ID_IOS (default: the
# bundle identifier of the target), SHAKE_SYMBOLS_DIR (default: build/symbols), SHAKE_ENDPOINT_URL.
#
# The script gives the dSYM, the Dart symbols, the bundle identifier and the version of the build to
# `dart run shake_flutter:upload_symbols`, the same command that you can run by hand.

if [ "$ACTION" != "install" ]; then
  exit 0
fi

APP_ID="${SHAKE_APP_ID_IOS:-$PRODUCT_BUNDLE_IDENTIFIER}"
API_KEY="${SHAKE_API_KEY_IOS:-$SHAKE_API_KEY}"
if [ -z "$API_KEY" ]; then
  echo "SHAKE_SCRIPT: SHAKE_API_KEY_IOS is not set, debug files are not uploaded."
  exit 0
fi

DSYM="$DWARF_DSYM_FOLDER_PATH/$DWARF_DSYM_FILE_NAME"
if [ ! -d "$DSYM" ]; then
  echo "SHAKE_SCRIPT: dSYM ($DSYM) not found, debug files are not uploaded."
  exit 0
fi

# The version of the app as it is in this build (Flutter sets it from pubspec.yaml or --build-name and --build-number).
INFO_PLIST="$TARGET_BUILD_DIR/$INFOPLIST_PATH"
VERSION_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO_PLIST" 2>/dev/null || echo "$MARKETING_VERSION")
VERSION_CODE=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$INFO_PLIST" 2>/dev/null || echo "$CURRENT_PROJECT_VERSION")

DART="dart"
if [ -x "$FLUTTER_ROOT/bin/dart" ]; then
  DART="$FLUTTER_ROOT/bin/dart"
fi

cd "${FLUTTER_APPLICATION_PATH:-$SRCROOT/..}" || exit 0

set -- run shake_flutter:upload_symbols --os ios --app-id "$APP_ID" --dsym "$DSYM" --version-name "$VERSION_NAME" --version-code "$VERSION_CODE"
# The Dart symbols of a build with --split-debug-info, if there are any.
SYMBOLS_DIR="${SHAKE_SYMBOLS_DIR:-$PWD/build/symbols}"
if [ -d "$SYMBOLS_DIR" ]; then
  set -- "$@" --symbols-dir "$SYMBOLS_DIR"
fi
if [ -n "$SHAKE_ENDPOINT_URL" ]; then
  set -- "$@" --endpoint-url "$SHAKE_ENDPOINT_URL"
fi
SHAKE_API_KEY="$API_KEY" "$DART" "$@"
STATUS=$?
if [ "$STATUS" -ne 0 ]; then
  echo "SHAKE_SCRIPT: upload failed (exit code $STATUS)."
  case "$SHAKE_FAIL_BUILD_ON_ERROR" in
    1|true) exit "$STATUS" ;;
  esac
fi
exit 0
