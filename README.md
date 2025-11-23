# Apple Font Extraction Tech Demo

## Overview

This project demonstrates how to extract Apple font files (such as `.ttf` and `.otf`) from official Apple DMG archives using a fully automated Bash script. The script is designed for educational and technical demonstration purposes only.

## What It Does

-   **Automates extraction** of font files from Apple DMG archives (`.dmg` files)
-   Handles DMG → PKG → Payload → CPIO → Fonts extraction pipeline
-   Checks for required tools (`7z`, `gunzip`, `cpio`)
-   Provides comprehensive logging and user feedback
-   Outputs all extracted fonts to the `extracted_fonts/` directory

## How It Works

1. Place the Apple DMG font archives (downloaded from Apple's public website) in the same directory as the script.
2. Run the script with `sudo` (recommended for file permissions):
    ```bash
    sudo ./script.sh
    ```
3. The script will:
    - Check for required dependencies
    - Extract all DMG files in the folder
    - Find and process PKG files inside each DMG
    - Extract font files and save them to `extracted_fonts/`
    - Write a detailed log file with a timestamp

## Important Notice

-   The DMG files referenced must be downloaded directly from Apple's public website by the user.
-   All Apple fonts remain the property of Apple Inc. and are subject to Apple's license terms.
-   This script is not intended for redistribution of Apple-owned fonts, but to demonstrate technical extraction methods for personal, educational, or archival use only.

## Disclaimer

This project and script are not affiliated with or endorsed by Apple Inc. Use at your own risk and always comply with Apple's licensing and usage terms for their fonts and software.
