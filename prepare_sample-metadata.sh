#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="filtered"
METADATA_OUT="sample-metadata.tsv"
TEMPLATE_FILE=""

usage() {
    cat <<EOF
Usage: $(basename "$0") [-i DIR] [-o FILE] [-t TEMPLATE] [-h]

Generate a QIIME 2 metadata TSV with column 1 populated from paired-end FASTQ basenames.

Options:
  -i DIR       Input directory containing *_R1*.fastq.gz and *_R2*.fastq.gz files (default: filtered)
  -o FILE      Output metadata TSV path (default: sample-metadata.tsv)
  -t TEMPLATE  Optional template TSV to copy header and #q2:types lines from
  -h           Show this help message and exit
EOF
}

while getopts ":i:o:t:h" opt; do
    case "$opt" in
        i) TARGET_DIR="$OPTARG" ;;
        o) METADATA_OUT="$OPTARG" ;;
        t) TEMPLATE_FILE="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Error: Option -$OPTARG requires an argument." >&2; usage; exit 1 ;;
        \?) echo "Error: Unknown option -$OPTARG" >&2; usage; exit 1 ;;
    esac
done

[[ -d "$TARGET_DIR" ]] || { echo "Error: Directory '$TARGET_DIR' not found." >&2; exit 1; }
ABS_DIR="$(cd "$TARGET_DIR" && pwd)"

# Write header and #q2:types (from template if provided, otherwise default 15-column layout)
if [[ -n "$TEMPLATE_FILE" ]]; then
    [[ -f "$TEMPLATE_FILE" ]] || { echo "Error: Template '$TEMPLATE_FILE' not found." >&2; exit 1; }
    head -n 2 "$TEMPLATE_FILE" | tr -d '\r' > "$METADATA_OUT"
else
    printf "#SampleID\tBarcodeSequence\tLinkerPrimerSequence\tSite\tYear\tMonth\tDay\tAge\tSubject\tReportedAntibioticUsage\tDaysSinceExperimentStart\tDescription\tsample type\n" > "$METADATA_OUT"
    printf "#q2:types\tcategorical\tcategorical\tcategorical\tnumeric\tnumeric\tnumeric\tnumeric\tcategorical\tcategorical\tnumeric\tcategorical\tcategorical\n" >> "$METADATA_OUT"
fi

# Build empty tab string matching the number of remaining columns
num_cols="$(head -n 1 "$METADATA_OUT" | awk -F'\t' '{print NF}')"
empty_tabs=""
for ((c = 1; c < num_cols; c++)); do
    empty_tabs+=$'\t'
done

# Populate column 1 with paired sample IDs
for r1 in "$ABS_DIR"/*_R1*.fastq.gz; do
    [[ -e "$r1" ]] || { echo "Error: No *_R1*.fastq.gz files found in $ABS_DIR" >&2; exit 1; }
    base="$(basename "$r1")"
    r2="$ABS_DIR/${base/_R1/_R2}"
    sample_id="${base%%_R1*}"

    [[ -f "$r2" ]] || { echo "Warning: Missing R2 for $r1, skipping." >&2; continue; }

    printf "%s%s\n" "$sample_id" "$empty_tabs" >> "$METADATA_OUT"
done

echo "Wrote metadata template to $METADATA_OUT"
