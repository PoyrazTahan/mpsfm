#!/bin/bash
# Multi-Reconstruction Pipeline - Creates multiple MP-SfM reconstructions
# Usage: ./multi_reconstruction.sh local/your_dataset

set -e

DATA_DIR=$1
if [[ -z "$DATA_DIR" ]]; then
    echo "Usage: $0 DATA_DIR"
    exit 1
fi

# Accuracy-focused configs
CONFIGS=(
    # "custom-experimental-accuracy"
    # "custom-mast3r-max-accuracy"
    "sp-roma-dense_m3dv2"
    "sp-mast3r-dense"
    # "sp-lg_depthpro"
    # "sp-lg_dav2"
    "paper/repr-sp-roma-dense_m3dv2"
    "paper/repr-sp-mast3r"
    "paper/repr-sp-lg_m3dv2"
)

echo "Creating multiple reconstructions for $DATA_DIR"

for config in "${CONFIGS[@]}"; do
    # config_name=$(basename "$config" | sed 's/repr-//')
    config_name=$(basename "$config" )
    
    # Create organized directory structure
    reconstruction_dir="$DATA_DIR/01_reconstruction/$config_name"
    cache_dir="$reconstruction_dir/cache_$config_name"
    
    # Skip if reconstruction already exists
    if [[ -d "$reconstruction_dir/rec" && -f "$reconstruction_dir/depths.h5" ]]; then
        echo "Skipping $config_name (already exists)"
        continue
    fi
    
    echo "Running $config_name..."
    mkdir -p "$reconstruction_dir"
    mkdir -p "$cache_dir"
    
    # Run MP-SfM reconstruction
    echo "[WARNING] | Change verbosity to 1 for html output"
    python reconstruct.py \
        --conf "$config" \
        --data_dir "$DATA_DIR" \
        --images_dir "$DATA_DIR/00_inputs/images" \
        --intrinsics_path "$DATA_DIR/00_inputs/intrinsics.yaml" \
        --cache_dir "$cache_dir" \
        --sfm_dir "$reconstruction_dir" \
        --extract \
        --verbose 0
    
    # Copy config for reference
    cp "configs/$config.yaml" "$reconstruction_dir/config_used.yaml"
    
    # Move sfm_outputs contents directly to reconstruction_dir (flatten structure)
    if [[ -d "$DATA_DIR/sfm_outputs" ]]; then
        mv "$DATA_DIR/sfm_outputs"/* "$reconstruction_dir/"
        rmdir "$DATA_DIR/sfm_outputs"
    fi
    
    echo "Completed $config_name -> $reconstruction_dir"
done

echo "All reconstructions complete. Structure:"
echo "$DATA_DIR/"
echo "├── 00_inputs/"
echo "│   ├── intrinsics.yaml"
echo "│   └── images/"
echo "└── 01_reconstruction/"
for config in "${CONFIGS[@]}"; do
    # config_name=$(basename "$config" | sed 's/repr-//')
    config_name=$(basename "$config" )
    echo "    ├── $config_name/"
    echo "    │   ├── cache_*/"
    echo "    │   ├── rec/ (COLMAP)"
    echo "    │   ├── depths.h5"
    echo "    │   └── config_used.yaml"
done