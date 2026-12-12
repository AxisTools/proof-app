#!/bin/sh
# Axis builder audit capture: every tab, sheet, and state, no Kayden needed.
# Run in CI after simulator boot + app install. $1 = simulator UDID, $2 = bundle id.
# States: 0 home 1 devices 2 ai 3 life 4 settings 5 model-sheet
#         6 next-move-sheet 7 ai-thinking 8 lights-radar 9 settings-end
#         10 control 11 right-now-preview 12 earn
# Never fatal: one bad state must not lose every screenshot.
UDID="$1"; BUNDLE="${2:-com.kayden.proofapp}"
mkdir -p Axis-screenshots
i=0
for name in home devices ai life settings model-sheet next-move ai-thinking lights-radar settings-end control right-now-preview earn; do
  echo "capture $i $name"
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" -axisTab "$i" || echo "launch failed $i $name"
  sleep 3
  xcrun simctl io "$UDID" screenshot "Axis-screenshots/$i-$name.png" || echo "screenshot failed $i $name"
  i=$((i+1))
done
ls -lh Axis-screenshots || true
