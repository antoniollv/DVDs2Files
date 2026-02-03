# DVDs to Files - DVD Conversion Toolkit

DVD to MP4 conversion suite with automatic scene detection and splitting.

## Features

- **Automated DVD conversion** to high-quality MP4 (H.264 CRF 16 + AAC stereo)
- **Automatic scene detection** and splitting
- **Smart title detection** from DVD metadata
- **Batch processing** of multiple files
- **Merge utility** for combining video segments
- **Shared function library** for code reuse

## Project Structure

```text
DVDs2Files/
├── lib/
│   └── common.sh          # Shared functions library
├── dvd_to_mp4.sh         # Main DVD converter
├── merge_mp4.sh          # Video merging utility
├── split_by_scenes.sh    # Scene-based video splitter
├── DVDs/                 # Input DVD folders
├── tmp/                  # Temporary files
└── videos/               # Output video files
```

## Requirements

- `ffmpeg` - Video processing
- `lsdvd` - DVD metadata extraction
- `bash` - Shell scripting (version 4.0+)

### Installation on Ubuntu/Debian

```bash
sudo apt-get install ffmpeg lsdvd
```

### Installation on macOS

```bash
brew install ffmpeg lsdvd
```

## Usage

### 1. DVD to MP4 Conversion

Converts DVD folders to MP4 files with automatic scene detection and splitting.

```bash
./dvd_to_mp4.sh <DVD_folder> [forced_title]
```

**Examples:**

```bash
# Automatic - saves to videos/dvd01/
./dvd_to_mp4.sh DVDs/dvd01

# Can also point directly to VIDEO_TS
./dvd_to_mp4.sh DVDs/dvd02/VIDEO_TS

# Force specific title (e.g., title 2)
./dvd_to_mp4.sh DVDs/dvd01 2
```

**Features:**

- Extracts DVD name and date from metadata
- Detects video format (PAL/NTSC)
- Converts each VOB to individual MP4
- Automatically splits by scene changes
- Generates detailed conversion log
- **Automatic output directory:** `videos/<dvd_name>/`

**Output naming:** `YYYYMMDD-DVDNAME_vob_XX_scene_YY.mp4`  
**Output location:** Files are saved in `videos/<dvd_name>/` (created automatically)

### 2. Merge Multiple MP4 Files

Combines multiple MP4 files into a single file.

```bash
./merge_mp4.sh <file1.mp4> <file2.mp4> [file3.mp4 ...]
```

**Examples:**

```bash
# Merge specific files
./merge_mp4.sh videos/20110801-DVD01_vob_01.mp4 videos/20110801-DVD01_vob_02.mp4

# Merge all MP4 in directory
./merge_mp4.sh videos/*.mp4
```

**Features:**

- Uses fast stream copy (no re-encoding)
- Automatic output naming (`PREFIX_full.mp4`)
- Optional deletion of source files after merge

**Output location:** `videos/PREFIX_full.mp4`

### 3. Split Video by Scenes

Detects scene changes and splits a video into separate files.

```bash
./split_by_scenes.sh <file.mp4> [threshold]
```

**Examples:**

```bash
# Default threshold (0.7)
./split_by_scenes.sh videos/20110801-DVD01_vob_01.mp4

# High sensitivity (more splits)
./split_by_scenes.sh videos/20110801-DVD01_vob_01.mp4 0.4

# Low sensitivity (fewer splits)
./split_by_scenes.sh videos/20110801-DVD01_vob_01.mp4 0.9
```

**Threshold guide:**

- `0.4` = Very sensitive, detects many changes
- `0.7` = Medium sensitivity (default)
- `0.9` = Only very abrupt scene changes

**Output naming:** `FILENAME_scene_XX.mp4`

## Common Library Functions

The `lib/common.sh` library provides reusable functions:

### Directory Management

- `ensure_directories <dir1> [dir2 ...]` - Create directories if they don't exist
- `ensure_project_directories [base_dir]` - Create DVDs/tmp/videos folders

### User Interaction

- `print_header "Title"` - Print formatted section header
- `confirm_action "Prompt"` - Ask for yes/no confirmation

### Video Processing

- `detect_scenes <file> [threshold]` - Detect scene timestamps
- `split_by_scenes <file> <timestamps> <pattern>` - Split video by timestamps

### Utilities

- `clean_dvd_name <name>` - Clean and normalize DVD names
- `find_video_ts <path>` - Locate VIDEO_TS directory
- `extract_base_name <file>` - Extract base filename without suffix

## Workflow Example

Complete workflow for processing a DVD:

```bash
# 1. Convert DVD to MP4 files (automatic scene splitting)
./dvd_to_mp4.sh DVDs/dvd01

# Output saved automatically to: videos/dvd01/

# 2. (Optional) Merge related scenes if needed
./merge_mp4.sh videos/dvd01/20110801-DVD01_vob_01_scene_01.mp4 \
               videos/dvd01/20110801-DVD01_vob_01_scene_02.mp4

# 3. (Optional) Re-split with different threshold
./split_by_scenes.sh videos/dvd01/20110801-DVD01_full.mp4 0.5
```

## Configuration

### DVD to MP4 Scene Threshold

Edit the `SCENE_THRESHOLD` variable in `dvd_to_mp4.sh`:

```bash
SCENE_THRESHOLD=0.8  # Default: 0.8 (less sensitive)
```

### Video Quality Settings

Default encoding settings in `dvd_to_mp4.sh`:

```bash
-c:v libx264 -preset veryfast -crf 16   # Video: H.264, CRF 16 (high quality)
-c:a aac -ac 2 -b:a 192k                # Audio: AAC stereo, 192 kbps
```

**CRF Scale (0-51):**

- `0` = Lossless
- `16` = High quality (current setting)
- `23` = Default
- `51` = Worst quality

## Troubleshooting

### "No valid DVD structure found"

- Ensure the path points to a VIDEO_TS folder
- Check for VIDEO_TS.IFO and .VOB files

### "Could not detect main title"

- Use forced title parameter: `./dvd_to_mp4.sh <input> 1`
- Check DVD structure with: `lsdvd <VIDEO_TS_folder>`

### "No scene changes detected"

- Try lower threshold: `./split_by_scenes.sh file.mp4 0.5`
- Some videos have minimal scene changes

### Permission denied

- Make scripts executable: `chmod +x *.sh`

## Logs

Conversion logs are stored in: `tmp/conversion.log`

View recent activity:

```bash
tail -f tmp/conversion.log
```

## License

This project is provided as-is for personal use.

## Contributing

Contributions welcome! Please ensure:

- All code and comments are in English
- Use lowercase variable names with underscores
- Test changes with real DVD samples
- Update documentation as needed
