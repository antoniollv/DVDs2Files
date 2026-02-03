# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Common functions library (`lib/common.sh`)
- Automatic DVD-specific subdirectory creation in output folder
- Directory existence validation for DVDs, tmp, and videos folders
- Scene detection and splitting functionality
- Merge utility for combining MP4 files
- Full English translation of all code and comments

### Changed

- All variables converted to UPPERCASE convention
- Output videos now organized in subdirectories by DVD name
- Merge script now outputs to same directory as input files

### Fixed

- Directory creation error handling
- Scene detection fallback when library not available

## [1.0.0] - 2026-02-03

### Added v1.0.0

- Initial release
- DVD to MP4 conversion with H.264 CRF 16
- Automatic title detection
- PAL/NTSC format detection
- VOB file processing
- Basic logging functionality

[Unreleased]: https://github.com/yourusername/DVDs2Files/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yourusername/DVDs2Files/releases/tag/v1.0.0
