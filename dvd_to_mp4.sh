#!/bin/bash

# ============================================================
# Advanced DVD to MP4 converter by chapters
# H.264 CRF 16 + AAC stereo
# Fully automated
# ============================================================

# Load common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/lib/common.sh" ]; then
  source "$SCRIPT_DIR/lib/common.sh"
fi

# Scene detection threshold (0.0-1.0, higher = less sensitive)
SCENE_THRESHOLD=0.8

INPUT_DIR="$1"
FORCED_TITLE="$2"

echo "=============================================="
echo "   DVD to MP4 Pro Converter"
echo "=============================================="

if [ -z "$INPUT_DIR" ]; then
  echo "Usage:"
  echo "  $0 <DVD_folder> [forced_title]"
  echo ""
  echo "Examples:"
  echo "  $0 DVDs/dvd01"
  echo "  $0 DVDs/dvd02/VIDEO_TS"
  echo "  $0 DVDs/dvd01 2    # Force title 2"
  echo ""
  echo "Output will be automatically saved to: videos/<dvd_name>/"
  exit 1
fi

# Convert to absolute path
INPUT_DIR=$(realpath "$INPUT_DIR")

# Detect VIDEO_TS structure
if [ -d "$INPUT_DIR/VIDEO_TS" ]; then
  echo "Detected VIDEO_TS inside $INPUT_DIR"
  INPUT_DIR="$INPUT_DIR/VIDEO_TS"
elif [ ! -f "$INPUT_DIR/VIDEO_TS.IFO" ]; then
  echo "ERROR: Valid DVD structure not found in $INPUT_DIR"
  echo "Must contain VIDEO_TS/ or .IFO/.VOB files"
  exit 1
fi

# Extract DVD base directory name for output folder (as fallback)
DVD_BASE_NAME=$(basename "$(dirname "$INPUT_DIR")")

# Determine output base directory
OUTPUT_BASE="$SCRIPT_DIR/videos"

# Ensure output base directory exists
ensure_directories "$OUTPUT_BASE" || {
  echo "ERROR: Could not create output base directory"
  exit 1
}

# Create local tmp directory in current location
TMP_DIR="./tmp"
ensure_directories "$TMP_DIR" || {
  echo "ERROR: Could not create tmp directory"
  exit 1
}
# Convert to absolute path before cd
TMP_DIR=$(realpath "$TMP_DIR")

# Set log to tmp directory
LOG_FILE="$TMP_DIR/conversion.log"

exec > >(tee -a "$LOG_FILE") 2>&1

cd "$INPUT_DIR" || {
  echo "Cannot access $INPUT_DIR"
  exit 1
}

echo ""
echo "Input directory:  $INPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo ""

# -------- DVD Name and DateTime extraction --------

echo "Extracting DVD metadata..."

# Try to get DVD name from lsdvd
DVD_NAME=$(lsdvd -Oy "$INPUT_DIR" 2>/dev/null | grep -oP "Disc Title: '\K[^']+")

if [ -z "$DVD_NAME" ] || [ "$DVD_NAME" = "UNKNOWN" ] || [ "$DVD_NAME" = "" ]; then
  # Use parent directory name as fallback
  PARENT_DIR=$(dirname "$INPUT_DIR")
  DVD_NAME=$(basename "$PARENT_DIR")
  echo "DVD name from directory: $DVD_NAME"
else
  echo "DVD name from metadata: $DVD_NAME"
fi

# Clean DVD name (replace spaces with underscores, remove special chars)
if type clean_dvd_name &> /dev/null; then
  DVD_NAME=$(clean_dvd_name "$DVD_NAME")
else
  DVD_NAME=$(echo "$DVD_NAME" | tr ' ' '_' | tr -cd '[:alnum:]_-' | tr '[:lower:]' '[:upper:]')
fi

# Extract creation date from VOB files (using stat)
# Try to get the oldest modification time from VOB files as recording date
OLDEST_VOB=$(ls -t VTS_*_*.VOB 2>/dev/null | tail -n1)

if [ -n "$OLDEST_VOB" ]; then
  # Try to extract date from file modification time
  DVD_DATE=$(stat -c %y "$OLDEST_VOB" 2>/dev/null | cut -d' ' -f1 | tr -d '-')
  
  if [ -z "$DVD_DATE" ]; then
    # Fallback to current date
    DVD_DATE=$(date +%Y%m%d)
    echo "Using current date as fallback"
  else
    echo "Date from VOB files: $DVD_DATE"
  fi
else
  # Fallback to current date
  DVD_DATE=$(date +%Y%m%d)
  echo "Using current date as fallback"
fi

# Create base filename: DATE-NAME
BASE_FILENAME="${DVD_DATE}-${DVD_NAME}"
echo "Base name: $BASE_FILENAME"

# Determine final output directory using DVD name from metadata
# If metadata name is valid, use it; otherwise fall back to base directory name
if [ "$DVD_NAME" != "UNKNOWN" ] && [ -n "$DVD_NAME" ]; then
  OUTPUT_DIR="$OUTPUT_BASE/$DVD_NAME"
else
  OUTPUT_DIR="$OUTPUT_BASE/$DVD_BASE_NAME"
fi

# Create the final output directory
ensure_directories "$OUTPUT_DIR" || {
  echo "ERROR: Could not create DVD output directory"
  exit 1
}

echo "Final output directory: $OUTPUT_DIR"
echo ""

# -------- Title detection --------

if [ -n "$FORCED_TITLE" ]; then
  echo "Using title FORCED by user: $FORCED_TITLE"
  MAIN_TITLE="$FORCED_TITLE"
else
  echo "Attempting to automatically detect main title..."

  MAIN_TITLE=$(lsdvd -Oy . 2>/dev/null | grep "Longest track" | awk '{print $3}')

  if [ -z "$MAIN_TITLE" ]; then
    echo "Could not detect main title with lsdvd."

    FIRST_TITLE=$(lsdvd . 2>/dev/null | grep -E "^Title: [0-9]+" | head -n1 | awk '{print $2}' | tr -d ,)

    if ! [[ "$FIRST_TITLE" =~ ^[0-9]+$ ]]; then
      FIRST_TITLE=""
    fi

    if [ -n "$FIRST_TITLE" ]; then
      echo "Using first title found: $FIRST_TITLE"
      MAIN_TITLE="$FIRST_TITLE"
    else
      echo "Complete detection failure. Using default title: 1"
      MAIN_TITLE=1
    fi
  fi
fi

echo "Selected title: $MAIN_TITLE"

if ! [[ "$MAIN_TITLE" =~ ^[0-9]+$ ]]; then
  echo "ERROR: Detected title is not numeric. Using 1 for safety."
  MAIN_TITLE=1
fi

TITLE_NUM=$(printf "%02d" "$MAIN_TITLE")

# -------- File verification --------

if [ ! -f "VTS_${TITLE_NUM}_1.VOB" ]; then
  echo "VTS_${TITLE_NUM}_1.VOB does not exist"
  echo "Attempting to use VTS_01 as last resort"
  TITLE_NUM="01"
fi

echo "Using VTS_${TITLE_NUM} set"

# -------- Create VOB list --------

ls VTS_${TITLE_NUM}_*.VOB 2>/dev/null | sort > "$TMP_DIR/vob_list.txt"

if [ ! -s "$TMP_DIR/vob_list.txt" ]; then
  echo "ERROR: No VOB files found for VTS_${TITLE_NUM}"
  exit 1
fi

echo ""
echo "Detected files:"
cat "$TMP_DIR/vob_list.txt"
echo ""

# Create list with absolute paths for ffmpeg
sed "s|^|file '$INPUT_DIR/|;s|$|'|" "$TMP_DIR/vob_list.txt" > "$TMP_DIR/files.txt"

# -------- Detect video system --------

echo "Detecting video format..."

VIDEO_INFO=$(ffprobe -v error -select_streams v:0 \
  -show_entries stream=width,height \
  -of csv=p=0 "VTS_${TITLE_NUM}_1.VOB")

echo "Detected resolution: $VIDEO_INFO"

case "$VIDEO_INFO" in
  "720,576")
    VIDEO_FORMAT="PAL"
    ;;
  "720,480")
    VIDEO_FORMAT="NTSC"
    ;;
  *)
    VIDEO_FORMAT="UNKNOWN"
    ;;
esac

echo "Detected system: $VIDEO_FORMAT"
echo ""

# -------- Conversion --------

echo "Starting conversion to H.264 CRF 16 (high quality)..."
echo "Converting each VOB to individual MP4..."
echo ""

VOB_NUM=1
for VOB_FILE in VTS_${TITLE_NUM}_*.VOB; do
  if [ ! -f "$VOB_FILE" ]; then
    continue
  fi
  
  OUTPUT_FILE="$OUTPUT_DIR/${BASE_FILENAME}_vob_$(printf "%02d" $VOB_NUM).mp4"
  
  echo "Processing $VOB_FILE -> $(basename "$OUTPUT_FILE")"
  
  ffmpeg -analyzeduration 100M -probesize 100M \
    -fflags +genpts \
    -i "$VOB_FILE" \
    -map 0:v:0 -map 0:a:0 \
    -c:v libx264 -preset veryfast -crf 16 \
    -c:a aac -ac 2 -b:a 192k \
    -movflags +faststart \
    "$OUTPUT_FILE"
  
  if [ ! -f "$OUTPUT_FILE" ]; then
    echo "ERROR: Could not create $OUTPUT_FILE"
    exit 1
  fi
  
  VOB_NUM=$((VOB_NUM + 1))
done

echo ""
echo "Conversion completed"
echo ""

# -------- Scene-based splitting --------

echo "=============================================="
echo "   Scene detection and splitting"
echo "=============================================="
echo "Threshold: $SCENE_THRESHOLD"
echo ""

for VOB_MP4 in "$OUTPUT_DIR"/${BASE_FILENAME}_vob_*.mp4; do
  if [ ! -f "$VOB_MP4" ]; then
    continue
  fi
  
  SCENE_BASE_NAME=$(basename "$VOB_MP4" .mp4)
  echo "Processing: $SCENE_BASE_NAME"
  
  # Detect scene changes using library function if available
  if type detect_scenes &> /dev/null; then
    TIMESTAMPS=$(detect_scenes "$VOB_MP4" "$SCENE_THRESHOLD")
  else
    TIMESTAMPS=$(ffmpeg -i "$VOB_MP4" -vf "select='gt(scene,$SCENE_THRESHOLD)',showinfo" -f null - 2>&1 | grep "pts_time" | sed 's/.*pts_time:\([0-9.]*\).*/\1/')
  fi
  
  if [ -z "$TIMESTAMPS" ]; then
    echo "  No scene changes detected, keeping original file"
    continue
  fi
  
  SCENE_COUNT=$(echo "$TIMESTAMPS" | wc -l)
  echo "  Detected scenes: $SCENE_COUNT"
  
  # Convert timestamps to comma-separated list
  SEGMENT_TIMES=$(echo "$TIMESTAMPS" | tr '\n' ',' | sed 's/,$//')
  
  echo "  Splitting..."
  
  # Split by scenes
  ffmpeg -i "$VOB_MP4" \
    -f segment -segment_times "$SEGMENT_TIMES" \
    -c copy -reset_timestamps 1 \
    "$OUTPUT_DIR/${SCENE_BASE_NAME}_scene_%02d.mp4" 2>&1 | grep -E "^(Output|frame=)" | tail -1
  
  # Check if scenes were created
  SCENE_FILES=$(ls "$OUTPUT_DIR/${SCENE_BASE_NAME}_scene_"*.mp4 2>/dev/null | wc -l)
  
  if [ "$SCENE_FILES" -gt 0 ]; then
    echo "  ✓ Generated $SCENE_FILES scene files"
    echo "  Deleting intermediate file: $SCENE_BASE_NAME.mp4"
    rm -f "$VOB_MP4"
  else
    echo "  ✗ Error splitting, keeping original file"
  fi
  
  echo ""
done

echo "Scene splitting completed"
echo ""

# -------- Summary --------

echo ""
echo "=============================================="
echo "PROCESS COMPLETED"
echo "=============================================="
echo "DVD Name: $DVD_NAME"
echo "Date: $DVD_DATE"
echo "DVD Format: $VIDEO_FORMAT"
echo "Title used: $MAIN_TITLE"
echo "Scene threshold: $SCENE_THRESHOLD"
echo ""
echo "Created files:"
ls -lh "$OUTPUT_DIR"/${BASE_FILENAME}*.mp4 2>/dev/null
echo ""
echo "Full log at: $LOG_FILE"

# Cleanup
rm -f "$TMP_DIR/files.txt" "$TMP_DIR/vob_list.txt"

exit 0
