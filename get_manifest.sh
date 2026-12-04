#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="filtered"
MANIFEST_OUT="manifest.tsv"

usage() {
    cat <<EOF
Usage: $(basename "$0") [-i DIR] [-o FILE] [-h]

Generate a QIIME 2 PairedEndFastqManifestPhred33V2 manifest from paired-end FASTQ files.

Options:
  -i DIR    Input directory containing *_R1*.fastq.gz and *_R2*.fastq.gz files (default: filtered)
  -o FILE   Output manifest file path (default: manifest.tsv)
  -h        Show this help message and exit
EOF
}

while getopts ":i:o:h" opt; do
    case "$opt" in
        i) TARGET_DIR="$OPTARG" ;;
        o) MANIFEST_OUT="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Error: Option -$OPTARG requires an argument." >&2; usage; exit 1 ;;
        \?) echo "Error: Unknown option -$OPTARG" >&2; usage; exit 1 ;;
    esac
done

[[ -d "$TARGET_DIR" ]] || { echo "Error: Directory '$TARGET_DIR' not found." >&2; exit 1; }
ABS_DIR="$(cd "$TARGET_DIR" && pwd)"

# Write QIIME 2 PairedEndFastqManifestPhred33V2 header with one row per sample
printf "sample-id\tforward-absolute-filepath\treverse-absolute-filepath\n" > "$MANIFEST_OUT"

# Loop over R1 files and pair forward and reverse paths on a single row
for r1 in "$ABS_DIR"/*_R1*.fastq.gz; do
    [[ -e "$r1" ]] || { echo "Error: No *_R1*.fastq.gz files found in $ABS_DIR" >&2; exit 1; }
    base="$(basename "$r1")"
    r2="$ABS_DIR/${base/_R1/_R2}"
    sample_id="${base%%_R1*}"

    [[ -f "$r2" ]] || { echo "Warning: Missing R2 for $r1, skipping." >&2; continue; }

    printf "%s\t%s\t%s\n" "$sample_id" "$r1" "$r2" >> "$MANIFEST_OUT"
done

echo "Wrote V2 manifest to $MANIFEST_OUT"
