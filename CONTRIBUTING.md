# Contributing to DVDs2Files

Thank you for considering contributing to DVDs2Files! This document provides guidelines for contributing to the project.

## Code of Conduct

This project adheres to a code of conduct. By participating, you are expected to uphold this code.

## How to Contribute

### Reporting Bugs

If you find a bug, please create an issue with:

- Clear description of the problem
- Steps to reproduce
- Expected vs actual behavior
- System information (OS, ffmpeg version, lsdvd version)
- Sample DVD structure if possible

### Suggesting Enhancements

Enhancement suggestions are welcome! Please create an issue with:

- Use case and benefits
- Possible implementation approach

### Pull Requests

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Make your changes
4. Test thoroughly with real DVD samples
5. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
6. Push to the branch (`git push origin feature/AmazingFeature`)
7. Open a Pull Request

## Development Guidelines

### Code Style

- Use bash best practices
- All code and comments must be in English
- Use UPPERCASE for variables
- Use descriptive variable names
- Add comments for complex logic
- Follow existing code structure

### Testing

Before submitting a PR:

- Test with different DVD structures
- Test with PAL and NTSC formats
- Verify scene detection with various thresholds
- Check error handling
- Validate syntax with `bash -n script.sh`

### Commit Messages

- Use clear, descriptive commit messages
- Start with a verb (Add, Fix, Update, Remove)
- Reference issue numbers when applicable
- Example: `Fix scene detection for short videos (#123)`

## Project Structure

```text
DVDs2Files/
├── lib/
│   └── common.sh          # Shared functions
├── dvd_to_mp4.sh         # Main converter
├── merge_mp4.sh          # Merge utility
├── split_by_scenes.sh    # Scene splitter
└── README.md             # Documentation
```

## Adding New Features

When adding new features:

1. Consider if functionality should go in `lib/common.sh`
2. Update documentation in README.md
3. Add examples if applicable
4. Maintain backward compatibility when possible

## Questions?

Feel free to open an issue for questions or clarifications.

Thank you for contributing!
