#!/bin/bash

# ============================================================
# Common functions library for DVD processing scripts
# Source this file in your scripts with: source "$(dirname "$0")/lib/common.sh"
# ============================================================

# Colors for output
COLOR_RESET='\033[0m'
COLOR_GREEN='\033[0;32m'
COLOR_RED='\033[0;31m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;34m'

# ============================================================
# Directory Management
# ============================================================

# Ensure required directories exist
# Usage: ensure_directories [DIR1] [DIR2] ...
ensure_directories() {
  local dir
  for dir in "$@"; do
    if [ ! -d "$dir" ]; then
      echo "Creating directory: $dir"
      mkdir -p "$dir"
      if [ $? -ne 0 ]; then
        echo "ERROR: Could not create directory: $dir"
        return 1
      fi
    fi
  done
  return 0
}

# Ensure standard project directories exist (DVDs, tmp, videos)
ensure_project_directories() {
  local base_dir="${1:-.}"
  ensure_directories "$base_dir/DVDs" "$base_dir/tmp" "$base_dir/videos"
  return $?
}

# ============================================================
# User Interaction
# ============================================================

# Print a formatted header
# Usage: print_header "Title"
print_header() {
  local title="$1"
  echo ""
  echo "=============================================="
  echo "   $title"
  echo "=============================================="
}

# Print a formatted section separator
print_separator() {
  echo "=============================================="
}

# Ask for user confirmation (y/N)
# Usage: if confirm_action "Delete files?"; then ...
confirm_action() {
  local prompt="${1:-Continue?}"
  read -p "$prompt (y/N): " -n 1 -r
  echo
  [[ $REPLY =~ ^[YySs]$ ]]
  return $?
}

# ============================================================
# Video Processing
# ============================================================

# Detect scene changes in a video file
# Usage: detect_scenes <input_file> <threshold>
# Returns: List of timestamps (one per line)
detect_scenes() {
  local input_file="$1"
  local threshold="${2:-0.7}"
  
  if [ ! -f "$input_file" ]; then
    echo "ERROR: File not found: $input_file" >&2
    return 1
  fi
  
  ffmpeg -i "$input_file" \
    -vf "select='gt(scene,$threshold)',showinfo" \
    -f null - 2>&1 | \
    grep "pts_time" | \
    sed 's/.*pts_time:\([0-9.]*\).*/\1/'
}

# Split video by scene timestamps
# Usage: split_by_scenes <input_file> <timestamps> <output_pattern>
split_by_scenes() {
  local input_file="$1"
  local timestamps="$2"
  local output_pattern="$3"
  
  if [ -z "$timestamps" ]; then
    echo "ERROR: No timestamps provided" >&2
    return 1
  fi
  
  # Convert timestamps to comma-separated list
  local segment_times=$(echo "$timestamps" | tr '\n' ',' | sed 's/,$//')
  
  ffmpeg -i "$input_file" \
    -f segment -segment_times "$segment_times" \
    -c copy -reset_timestamps 1 \
    "$output_pattern"
  
  return $?
}

# ============================================================
# File Validation
# ============================================================

# Check if file exists
# Usage: if file_exists "file.mp4"; then ...
file_exists() {
  [ -f "$1" ]
  return $?
}

# Check if all files in list exist
# Usage: if all_files_exist file1.mp4 file2.mp4; then ...
all_files_exist() {
  local file
  for file in "$@"; do
    if [ ! -f "$file" ]; then
      echo "ERROR: File not found: $file"
      return 1
    fi
  done
  return 0
}

# ============================================================
# Logging
# ============================================================

# Log message with timestamp
# Usage: log_message "Processing started"
log_message() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# Log error message
# Usage: log_error "Failed to process file"
log_error() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" >&2
}

# ============================================================
# DVD Utilities
# ============================================================

# Clean DVD name (remove special characters, spaces to underscores)
# Usage: cleaned_name=$(clean_dvd_name "$raw_name")
clean_dvd_name() {
  echo "$1" | tr ' ' '_' | tr -cd '[:alnum:]_-' | tr '[:lower:]' '[:upper:]'
}

# Detect VIDEO_TS directory
# Usage: video_ts_dir=$(find_video_ts "/path/to/dvd")
find_video_ts() {
  local search_dir="$1"
  
  if [ -d "$search_dir/VIDEO_TS" ]; then
    echo "$search_dir/VIDEO_TS"
    return 0
  elif [ -f "$search_dir/VIDEO_TS.IFO" ]; then
    echo "$search_dir"
    return 0
  else
    echo "ERROR: No valid DVD structure found in $search_dir" >&2
    return 1
  fi
}

# ============================================================
# String utilities
# ============================================================

# Extract base filename without suffix pattern
# Usage: base=$(extract_base_name "video_scene_01.mp4")
extract_base_name() {
  local filename="$1"
  basename "$filename" | \
    sed -E 's/_scene_[0-9]+\.mp4$//' | \
    sed -E 's/_vob_[0-9]+\.mp4$//' | \
    sed -E 's/_cap_[0-9]+\.mp4$//' | \
    sed 's/\.mp4$//'
}

# ============================================================
# Export functions to be available in calling scripts
# ============================================================

export -f ensure_directories
export -f ensure_project_directories
export -f print_header
export -f print_separator
export -f confirm_action
export -f detect_scenes
export -f split_by_scenes
export -f file_exists
export -f all_files_exist
export -f log_message
export -f log_error
export -f clean_dvd_name
export -f find_video_ts
export -f extract_base_name
