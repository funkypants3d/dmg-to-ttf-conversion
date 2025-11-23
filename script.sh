#!/bin/bash

################################################################################
# Apple Font Extraction Script
# Extracts .ttf and .otf font files from Apple .dmg archives
# Author: Automated Script
# Date: 2025-11-23
################################################################################

# Don't exit on error - we want to continue processing even if one DMG fails
set +e

# Get script directory and create log file
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
LOG_FILE="${SCRIPT_DIR}/appleFontExtraction.${TIMESTAMP}.log"
OUTPUT_DIR="${SCRIPT_DIR}/extracted_fonts"

# Initialize log file
exec > >(tee -a "${LOG_FILE}") 2>&1

################################################################################
# Helper Functions
################################################################################

log_info() {
    echo "[INFO] $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_success() {
    echo "[SUCCESS] $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_error() {
    echo "[ERROR] $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

log_warning() {
    echo "[WARNING] $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

################################################################################
# Check Required Tools
################################################################################

check_dependencies() {
    log_info "Checking required dependencies..."
    
    local missing_tools=()
    
    # Check for 7z
    if ! command -v 7z &> /dev/null; then
        missing_tools+=("p7zip-full (provides 7z)")
    fi
    
    # Check for gunzip
    if ! command -v gunzip &> /dev/null; then
        missing_tools+=("gzip (provides gunzip)")
    fi
    
    # Check for cpio
    if ! command -v cpio &> /dev/null; then
        missing_tools+=("cpio")
    fi
    
    if [ ${#missing_tools[@]} -ne 0 ]; then
        log_error "Missing required tools:"
        for tool in "${missing_tools[@]}"; do
            echo "  - ${tool}"
        done
        log_info "Install missing tools with: sudo apt-get install p7zip-full gzip cpio"
        exit 1
    fi
    
    log_success "All required dependencies are installed"
}

################################################################################
# Extract Font Files from PKG
################################################################################

extract_fonts_from_pkg() {
    local pkg_file="$1"
    local temp_dir="$2"
    local font_name="$3"
    
    log_info "Processing package: ${font_name}"
    
    # Extract the .pkg file
    log_info "  Extracting .pkg archive..."
    7z x "${pkg_file}" -o"${temp_dir}" > /dev/null 2>&1
    
    # Find the Payload file
    local payload_file=$(find "${temp_dir}" -name "Payload" -type f | head -1)
    
    if [ -z "${payload_file}" ]; then
        log_error "  Could not find Payload file in ${pkg_file}"
        return 1
    fi
    
    log_info "  Found Payload file: ${payload_file}"
    
    # Get the directory containing the Payload
    local payload_dir=$(dirname "${payload_file}")
    
    # Decompress and extract the Payload (gzipped cpio archive)
    log_info "  Decompressing Payload..."
    cd "${payload_dir}"
    gunzip -c Payload > Payload.cpio 2>/dev/null
    
    log_info "  Extracting cpio archive..."
    cpio -idm < Payload.cpio > /dev/null 2>&1
    
    # Find and copy font files
    log_info "  Searching for font files..."
    local font_files=$(find . -type f \( -name "*.ttf" -o -name "*.otf" \) 2>/dev/null)
    
    if [ -z "${font_files}" ]; then
        log_warning "  No font files found in ${font_name}"
        cd "${SCRIPT_DIR}"
        return 1
    fi
    
    local font_count=0
    while IFS= read -r font_file; do
        if [ -n "${font_file}" ]; then
            if cp -f "${font_file}" "${OUTPUT_DIR}/" 2>/dev/null; then
                font_count=$((font_count + 1))
            else
                log_warning "  Failed to copy: ${font_file}"
            fi
        fi
    done <<< "${font_files}"
    
    log_success "  Extracted ${font_count} font file(s) from ${font_name}"
    
    cd "${SCRIPT_DIR}"
    return 0
}

################################################################################
# Extract Fonts from DMG
################################################################################

extract_fonts_from_dmg() {
    local dmg_file="$1"
    local dmg_name=$(basename "${dmg_file}" .dmg)
    
    log_info "=================================================="
    log_info "Processing DMG: ${dmg_name}"
    log_info "=================================================="
    
    # Create temporary directory for this DMG
    local temp_dir="${SCRIPT_DIR}/temp_${dmg_name}_$$"
    mkdir -p "${temp_dir}"
    
    # Extract the DMG file
    log_info "Extracting DMG archive..."
    7z x "${dmg_file}" -o"${temp_dir}" > /dev/null 2>&1
    
    if [ $? -ne 0 ]; then
        log_error "Failed to extract ${dmg_file}"
        rm -rf "${temp_dir}"
        return 1
    fi
    
    # Find .pkg files in the extracted content
    log_info "Searching for .pkg files..."
    local pkg_files=$(find "${temp_dir}" -name "*.pkg" -type f 2>/dev/null)
    
    if [ -z "${pkg_files}" ]; then
        log_error "No .pkg files found in ${dmg_name}"
        rm -rf "${temp_dir}"
        return 1
    fi
    
    # Process each .pkg file found
    local pkg_count=0
    while IFS= read -r pkg_file; do
        ((pkg_count++))
        local pkg_temp_dir="${temp_dir}/pkg_${pkg_count}"
        mkdir -p "${pkg_temp_dir}"
        extract_fonts_from_pkg "${pkg_file}" "${pkg_temp_dir}" "$(basename "${pkg_file}")"
    done <<< "${pkg_files}"
    
    # Cleanup temporary directory
    log_info "Cleaning up temporary files..."
    rm -rf "${temp_dir}"
    
    log_success "Completed processing ${dmg_name}"
    echo ""
    
    return 0
}

################################################################################
# Main Script
################################################################################

main() {
    log_info "=================================================="
    log_info "Apple Font Extraction Script"
    log_info "=================================================="
    log_info "Script directory: ${SCRIPT_DIR}"
    log_info "Log file: ${LOG_FILE}"
    log_info "Output directory: ${OUTPUT_DIR}"
    echo ""
    
    # Check if running as root (since script is meant to be run with sudo)
    if [ "$EUID" -eq 0 ]; then
        log_info "Running as root/sudo"
    else
        log_warning "Not running as root - this may cause issues with some operations"
    fi
    echo ""
    
    # Check dependencies
    check_dependencies
    echo ""
    
    # Create output directory
    log_info "Creating output directory..."
    mkdir -p "${OUTPUT_DIR}"
    log_success "Output directory ready: ${OUTPUT_DIR}"
    echo ""
    
    # Find all .dmg files in the script directory
    log_info "Searching for .dmg files..."
    local dmg_files=$(find "${SCRIPT_DIR}" -maxdepth 1 -name "*.dmg" -type f 2>/dev/null)
    
    if [ -z "${dmg_files}" ]; then
        log_error "No .dmg files found in ${SCRIPT_DIR}"
        exit 1
    fi
    
    local dmg_count=$(echo "${dmg_files}" | wc -l)
    log_info "Found ${dmg_count} .dmg file(s) to process"
    echo ""
    
    # Process each DMG file
    local success_count=0
    local failed_count=0
    
    while IFS= read -r dmg_file; do
        if extract_fonts_from_dmg "${dmg_file}"; then
            ((success_count++))
        else
            ((failed_count++))
        fi
    done <<< "${dmg_files}"
    
    # Final summary
    log_info "=================================================="
    log_info "EXTRACTION COMPLETE"
    log_info "=================================================="
    log_info "DMG files processed: ${dmg_count}"
    log_success "  Successful: ${success_count}"
    if [ ${failed_count} -gt 0 ]; then
        log_error "  Failed: ${failed_count}"
    fi
    echo ""
    
    # Count extracted fonts
    local total_fonts=$(find "${OUTPUT_DIR}" -type f \( -name "*.ttf" -o -name "*.otf" \) 2>/dev/null | wc -l)
    log_success "Total font files extracted: ${total_fonts}"
    
    # Font family breakdown
    if [ ${total_fonts} -gt 0 ]; then
        echo ""
        log_info "Font family breakdown:"
        local ny_count=$(find "${OUTPUT_DIR}" -type f -name "NewYork*" 2>/dev/null | wc -l)
        local sf_compact_count=$(find "${OUTPUT_DIR}" -type f -name "SF-Compact*" 2>/dev/null | wc -l)
        local sf_mono_count=$(find "${OUTPUT_DIR}" -type f -name "SF-Mono*" 2>/dev/null | wc -l)
        local sf_pro_count=$(find "${OUTPUT_DIR}" -type f -name "SF-Pro*" 2>/dev/null | wc -l)
        local sf_other_count=$(find "${OUTPUT_DIR}" -type f -name "SF*" 2>/dev/null | wc -l)
        sf_other_count=$((sf_other_count - sf_compact_count - sf_mono_count - sf_pro_count))
        
        [ ${ny_count} -gt 0 ] && log_info "  - New York fonts: ${ny_count}"
        [ ${sf_compact_count} -gt 0 ] && log_info "  - SF Compact fonts: ${sf_compact_count}"
        [ ${sf_mono_count} -gt 0 ] && log_info "  - SF Mono fonts: ${sf_mono_count}"
        [ ${sf_pro_count} -gt 0 ] && log_info "  - SF Pro fonts: ${sf_pro_count}"
        [ ${sf_other_count} -gt 0 ] && log_info "  - Other SF fonts: ${sf_other_count}"
    fi
    
    echo ""
    log_info "All font files saved to: ${OUTPUT_DIR}"
    log_info "Log file saved to: ${LOG_FILE}"
    log_info "=================================================="
    
    exit 0
}

# Run main function
main
