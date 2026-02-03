#!/bin/bash

# ============================================================
# Script to detect and split a video by scene changes
# Usage: ./split_by_scenes.sh <file.mp4> [threshold]
# Example: ./split_by_scenes.sh 20110801-DVD01_vob_01.mp4 0.7
# ============================================================

# Load common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/lib/common.sh" ]; then
  source "$SCRIPT_DIR/lib/common.sh"
fi

if [ $# -lt 1 ]; then
  echo "Usage: $0 <file.mp4> [threshold]"
  echo ""
  echo "Parameters:"
  echo "  file.mp4   : Video file to process"
  echo "  threshold  : Detection sensitivity 0.0-1.0 (default: 0.7)"
  echo "               0.4 = very sensitive, detects many changes"
  echo "               0.7 = medium sensitivity"
  echo "               0.9 = only very abrupt changes"
  echo ""
  echo "Examples:"
  echo "  $0 videos/20110801-DVD01_vob_01.mp4"
  echo "  $0 videos/20110801-DVD01_vob_01.mp4 0.8"
  exit 1
fi

INPUT_FILE="$1"
THRESHOLD="${2:-0.7}"

if [ ! -f "$INPUT_FILE" ]; then
  echo "ERROR: File does not exist: $INPUT_FILE"
  exit 1
fi

# Get base name without extension
BASE_NAME=$(basename "$INPUT_FILE" .mp4)
OUTPUT_DIR=$(dirname "$INPUT_FILE")

# Ensure output directory exists
ensure_directories "$OUTPUT_DIR" || {
  echo "ERROR: Could not create output directory"
  exit 1
}

print_header "Scene Detection"
echo "File: $INPUT_FILE"
echo "Threshold: $THRESHOLD"
echo ""

# Detect scene changes using library function if available, otherwise inline
echo "Detecting scene changes..."
if type detect_scenes &> /dev/null; then
  TIMESTAMPS=$(detect_scenes "$INPUT_FILE" "$THRESHOLD")
else
  TIMESTAMPS=$(ffmpeg -i "$INPUT_FILE" -vf "select='gt(scene,$THRESHOLD)',showinfo" -f null - 2>&1 | grep "pts_time" | sed 's/.*pts_time:\([0-9.]*\).*/\1/')
fi

if [ -z "$TIMESTAMPS" ]; then
  echo "No scene changes detected with threshold $THRESHOLD"
  echo "Try with a lower threshold (e.g., 0.5)"
  exit 0
fi

SCENE_COUNT=$(echo "$TIMESTAMPS" | wc -l)
echo "Detected scenes: $SCENE_COUNT"
echo ""
echo "Timestamps:"
echo "$TIMESTAMPS"
echo ""

# Ask for confirmation
if type confirm_action &> /dev/null; then
  confirm_action "Do you want to split the video at these points?" || {
    echo "Operation cancelled"
    exit 0
  }
else
  read -p "Do you want to split the video at these points? (y/N): " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[YySs]$ ]]; then
    echo "Operation cancelled"
    exit 0
  fi
fi

# Convert timestamps to comma-separated list
SEGMENT_TIMES=$(echo "$TIMESTAMPS" | tr '\n' ',' | sed 's/,$//')

echo ""
echo "Splitting video..."

ffmpeg -i "$INPUT_FILE" \
  -f segment -segment_times "$SEGMENT_TIMES" \
  -c copy -reset_timestamps 1 \
  "$OUTPUT_DIR/${BASE_NAME}_scene_%02d.mp4"

if [ $? -eq 0 ]; then
  echo ""
  print_separator
  echo "Split completed"
  print_separator
  echo "Generated files:"
  ls -lh "$OUTPUT_DIR/${BASE_NAME}_scene_"*.mp4
  echo ""
  
  if type confirm_action &> /dev/null; then
    confirm_action "Do you want to delete the original file?" || exit 0
  else
    read -p "Do you want to delete the original file? (y/N): " -n 1 -r
    echo
    [[ ! $REPLY =~ ^[YySs]$ ]] && exit 0
  fi
  
  rm -f "$INPUT_FILE"
  echo "Original file deleted"
else
  echo "ERROR: Could not split the video"
  exit 1
fi

exit 0
