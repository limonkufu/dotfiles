#!/bin/bash
set -eu

workspace="${1:-}"
center_bonus="${AEROSPACE_OFFICE_CENTER_BONUS:-360}"
aerospace_bin="/opt/homebrew/bin/aerospace"

case "$workspace" in
  WEB|DEV|AI|DOCS|IAM|NOTES|PERSONAL|COMMS|SLACK|MEDIA|TMP)
    ;;
  *)
    exit 0
    ;;
esac

profile="${AEROSPACE_PROFILE_OVERRIDE:-}"
if [ -z "$profile" ]; then
  profile="$(/opt/homebrew/bin/flashspace get-profile 2>/dev/null || true)"
fi

if [ "$workspace" = "TMP" ]; then
  "$aerospace_bin" flatten-workspace-tree --workspace TMP >/dev/null 2>&1 || true
  "$aerospace_bin" layout --workspace TMP --root h_tiles >/dev/null 2>&1 || true
  "$aerospace_bin" balance-sizes --workspace TMP >/dev/null 2>&1 || true
  exit 0
fi

if [ "$profile" = "Home" ]; then
  "$aerospace_bin" flatten-workspace-tree --workspace "$workspace" >/dev/null 2>&1 || true
  "$aerospace_bin" layout --workspace "$workspace" --root h_accordion >/dev/null 2>&1 || true
  exit 0
fi

if [ "$profile" != "Default" ]; then
  exit 0
fi

windows_json() {
  "$aerospace_bin" list-windows --workspace "$workspace" --json \
    --format '%{window-id} %{app-bundle-id}' 2>/dev/null
}

first_window_id() {
  app_id="$1"
  windows_json | /usr/bin/jq -r --arg app "$app_id" \
    'first(.[] | select(."app-bundle-id" == $app) | ."window-id") // empty'
}

window_ids_for_bundle() {
  app_id="$1"
  windows_json | /usr/bin/jq -r --arg app "$app_id" \
    '.[] | select(."app-bundle-id" == $app) | ."window-id"'
}

swap_fully_left() {
  candidate_id="$1"
  [ -n "$candidate_id" ] || return 0
  count=0
  while [ "$count" -lt 16 ]; do
    "$aerospace_bin" swap --window-id "$candidate_id" left >/dev/null 2>&1 || break
    count=$((count + 1))
  done
}

pair_as_accordion() {
  left_id="$1"
  right_id="$2"
  [ -n "$left_id" ] && [ -n "$right_id" ] || return 0

  "$aerospace_bin" join-with --window-id "$left_id" right >/dev/null 2>&1 || return 0
  "$aerospace_bin" layout --window-id "$left_id" accordion >/dev/null 2>&1 || true
}

append_to_accordion() {
  candidate_id="$1"
  [ -n "$candidate_id" ] || return 0

  # The accordion is immediately to the left after the ordering pass. Joining
  # from the new member extends that right-hand rail on compatible trees;
  # failure leaves a safe extra tile rather than losing the window.
  "$aerospace_bin" join-with --window-id "$candidate_id" left >/dev/null 2>&1 || return 0
  "$aerospace_bin" layout --window-id "$candidate_id" accordion >/dev/null 2>&1 || true
}

group_as_accordion() {
  group_ids=("$@")
  if [ "${#group_ids[@]}" -lt 2 ]; then
    return 0
  fi

  pair_as_accordion "${group_ids[0]}" "${group_ids[1]}"
  group_index=2
  while [ "$group_index" -lt "${#group_ids[@]}" ]; do
    append_to_accordion "${group_ids[$group_index]}"
    group_index=$((group_index + 1))
  done
}

if [ "$workspace" != "DEV" ]; then
  "$aerospace_bin" flatten-workspace-tree --workspace "$workspace" >/dev/null 2>&1 || true
  "$aerospace_bin" layout --workspace "$workspace" --root h_tiles >/dev/null 2>&1 || true

  if [ "$workspace" = "COMMS" ]; then
    slack_ids=()
    other_comms_ids=()
    desired_comms_ids=()

    while IFS= read -r candidate_id; do
      [ -n "$candidate_id" ] && slack_ids+=("$candidate_id")
    done < <(window_ids_for_bundle com.tinyspeck.slackmacgap)

    for bundle_id in com.microsoft.Outlook com.apple.iCal; do
      while IFS= read -r candidate_id; do
        [ -n "$candidate_id" ] && other_comms_ids+=("$candidate_id")
      done < <(window_ids_for_bundle "$bundle_id")
    done

    for candidate_id in "${slack_ids[@]}"; do
      desired_comms_ids+=("$candidate_id")
    done
    for candidate_id in "${other_comms_ids[@]}"; do
      desired_comms_ids+=("$candidate_id")
    done

    index=$((${#desired_comms_ids[@]} - 1))
    while [ "$index" -ge 0 ]; do
      swap_fully_left "${desired_comms_ids[$index]}"
      index=$((index - 1))
    done

    group_as_accordion "${slack_ids[@]}"
    group_as_accordion "${other_comms_ids[@]}"
  fi

  "$aerospace_bin" balance-sizes --workspace "$workspace" >/dev/null 2>&1 || true
  exit 0
fi

chrome_id="$(first_window_id com.google.Chrome)"
claude_id="$(first_window_id com.anthropic.claudefordesktop)"
chatgpt_id="$(first_window_id com.openai.codex)"

desired_ids=()
ai_ids=()
right_ids=()

if [ -n "$claude_id" ]; then
  ai_ids+=("$claude_id")
fi
if [ -n "$chatgpt_id" ]; then
  ai_ids+=("$chatgpt_id")
fi

for bundle_id in \
  app.supabit.supacode \
  com.mitchellh.ghostty \
  dev.zed.Zed \
  com.microsoft.VSCode \
  dev.warp.Warp-Stable \
  com.cmuxterm.app; do
  while IFS= read -r candidate_id; do
    [ -n "$candidate_id" ] && right_ids+=("$candidate_id")
  done < <(window_ids_for_bundle "$bundle_id")
done

for candidate_id in "${ai_ids[@]}"; do
  desired_ids+=("$candidate_id")
done
if [ -n "$chrome_id" ]; then
  desired_ids+=("$chrome_id")
fi
for candidate_id in "${right_ids[@]}"; do
  desired_ids+=("$candidate_id")
done

"$aerospace_bin" flatten-workspace-tree --workspace DEV >/dev/null 2>&1 || true
"$aerospace_bin" layout --workspace DEV --root h_tiles >/dev/null 2>&1 || true

index=$((${#desired_ids[@]} - 1))
while [ "$index" -ge 0 ]; do
  swap_fully_left "${desired_ids[$index]}"
  index=$((index - 1))
done

group_as_accordion "${ai_ids[@]}"
group_as_accordion "${right_ids[@]}"

"$aerospace_bin" balance-sizes --workspace DEV >/dev/null 2>&1 || true
if [ -n "$chrome_id" ]; then
  "$aerospace_bin" resize --window-id "$chrome_id" width "+${center_bonus}" >/dev/null 2>&1 || true
fi
