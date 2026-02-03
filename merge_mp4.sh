#!/bin/bash

# ============================================================
# Script to merge multiple MP4 files into a single file
# Usage: ./merge_mp4.sh <file1.mp4> <file2.mp4> ...
# Example: ./merge_mp4.sh 20110801-DVD01_vob_01.mp4 20110801-DVD01_vob_02.mp4
# ============================================================

# Load common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/lib/common.sh" ]; then
  source "$SCRIPT_DIR/lib/common.sh"
fi

if [ $# -lt 2 ]; then
  echo "Usage: $0 <file1.mp4> <file2.mp4> [file3.mp4 ...]"
  echo ""
  echo "Examples:"
  echo "  $0 20110801-DVD01_vob_01.mp4 20110801-DVD01_vob_02.mp4"
  echo "  $0 videos/*.mp4"
  echo ""
  echo "Output filename will be automatically calculated as: PREFIX_full.mp4"
  exit 1
fi

# Ensure required directories exist
TMP_DIR="./tmp"
ensure_directories "$TMP_DIR" || {
  echo "ERROR: Could not create required directories"
  exit 1
}

# Get all input files
echo "Files to merge:"
for INPUT_FILE in "$@"; do
  if [ ! -f "$INPUT_FILE" ]; then
    echo "ERROR: File does not exist: $INPUT_FILE"
    exit 1
  fi
  echo "  - $INPUT_FILE"
done
echo ""

# Extract base name from first file (remove _vob_XX, _scene_XX or similar suffix)
FIRST_FILE=$(basename "$1")
if type extract_base_name &> /dev/null; then
  BASE_NAME=$(extract_base_name "$FIRST_FILE")
else
  BASE_NAME=$(echo "$FIRST_FILE" | sed -E 's/_scene_[0-9]+\.mp4$//' | sed -E 's/_vob_[0-9]+\.mp4$//' | sed -E 's/_cap_[0-9]+\.mp4$//' | sed 's/\.mp4$//')
fi

# Output to same directory as input files
OUTPUT_DIR=$(dirname "$1")

# Generate output filename
OUTPUT_FILE="$OUTPUT_DIR/${BASE_NAME}_full.mp4"

echo "Output file: $OUTPUT_FILE"
echo ""

# Ask for confirmation
if type confirm_action &> /dev/null; then
  confirm_action "Do you want to merge these $# files?" || {
    echo "Operation cancelled"
    exit 0
  }
else
  read -p "Do you want to merge these $# files? (y/N): " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[YySs]$ ]]; then
    echo "Operation cancelled"
    exit 0
  fi
fi

# Create concat file with absolute paths
for INPUT_FILE in "$@"; do
  echo "file '$(realpath "$INPUT_FILE")'"
done > "$TMP_DIR/merge_files.txt"

echo ""
echo "Merging files..."

ffmpeg -y -f concat -safe 0 -i "$TMP_DIR/merge_files.txt" \
  -c copy \
  "$OUTPUT_FILE"

if [ -f "$OUTPUT_FILE" ]; then
  echo ""
  echo "=============================================="
  echo "Merge completed successfully"
  echo "=============================================="
  echo "Output file: $OUTPUT_FILE"
  ls -lh "$OUTPUT_FILE"
  echo ""
  
  if type confirm_action &> /dev/null; then
    confirm_action "Do you want to delete the original files?" || exit 0
  else
    read -p "Do you want to delete the original files? (y/N): " -n 1 -r
    echo
    [[ ! $REPLY =~ ^[YySs]$ ]] && exit 0
  fi
  
  for INPUT_FILE in "$@"; do
    echo "Deleting $INPUT_FILE"
    rm -f "$INPUT_FILE"
  done
  echo "Original files deleted"
else
  echo "ERROR: Could not create output file"
fi

# Cleanup
rm -f "$TMP_DIR/merge_files.txt"

exit 0
