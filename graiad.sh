#!/bin/bash -l

# --- CONFIGURATION ---
REPO="OWNER/REPO_NAME"           # GitHub Repository (e.g., "edde746/plezy")
SEARCH_TERM="android"            # Filter for assets (e.g., "android")
LAST_VERSION_FILE="/root/.last_ver"  

# Web Directory setup
WEB_ROOT="/var/www/html/PROJECT_NAME"
OUTPUT_DIR="$WEB_ROOT/latest"
INDEX_FILE="$WEB_ROOT/index.html"
SHORTCODE="0000000"              # Your Downloader Shortcode

# --- PUSHOVER CREDENTIALS ---
PUSH_TOKEN="YOUR_APP_TOKEN"
PUSH_USER="YOUR_USER_KEY"

# 1. Error Handling & Logging
LOG_FILE="/var/log/app_updater.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "--- Update Started: $(date) ---"

# Ensure directories exist
mkdir -p "$OUTPUT_DIR"

# 2. Fetch Release Data
RELEASE_DATA=$(curl -s --connect-timeout 10 "https://api.github.com/repos/$REPO/releases/latest")
LATEST_TAG=$(echo "$RELEASE_DATA" | jq -r '.tag_name')
RELEASE_DATE=$(echo "$RELEASE_DATA" | jq -r '.published_at')

if [ -z "$LATEST_TAG" ] || [ "$LATEST_TAG" == "null" ]; then
    echo "ERROR: Failed to reach GitHub API. Check REPO string."
    exit 1
fi

# 3. Version Check
if [ -f "$LAST_VERSION_FILE" ] && [ "$(cat "$LAST_VERSION_FILE")" == "$LATEST_TAG" ] && [ -f "$INDEX_FILE" ]; then
    echo "Version $LATEST_TAG is already current. Skipping."
    exit 0
fi

# 4. Cleanup old assets
echo "Cleaning old assets in $OUTPUT_DIR..."
rm -f "$OUTPUT_DIR"/*.apk

# 5. Download and Process Assets
MAPFILE_URLS=$(echo "$RELEASE_DATA" | jq -r --arg search "$SEARCH_TERM" '.assets[] | select(.name | ascii_downcase | contains($search)) | .browser_download_url')

APK_COUNT=0
for URL in $MAPFILE_URLS; do
    ASSET_NAME=$(basename "$URL")
    NEW_APK_NAME="${ASSET_NAME%.tar.gz}.apk"
    
    echo "--> Downloading $ASSET_NAME..."
    if curl -L "$URL" -o "$ASSET_NAME"; then
        if [[ "$ASSET_NAME" == *.tar.gz ]]; then
            TEMP_DIR="/tmp/updater_$(date +%s)_$RANDOM"
            mkdir -p "$TEMP_DIR"
            tar -xzf "$ASSET_NAME" -C "$TEMP_DIR"
            
            INTERNAL_APK=$(find "$TEMP_DIR" -type f -iname "*.apk" -print -quit)
            if [ -n "$INTERNAL_APK" ]; then
                mv "$INTERNAL_APK" "$OUTPUT_DIR/$NEW_APK_NAME"
                ((APK_COUNT++))
            fi
            rm -rf "$TEMP_DIR"
            rm "$ASSET_NAME"
        fi
    else
        echo "ERROR: Failed to download $ASSET_NAME"
    fi
done

# 6. Generate Generic HTML Index
cat <<EOF > "$INDEX_FILE"
<!DOCTYPE html>
<html>
<head>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>App Downloads</title>
    <style>
        body { font-family: sans-serif; background: #121212; color: #eee; padding: 20px; }
        .container { max-width: 500px; margin: auto; }
        h1 { color: #bb86fc; text-align: center; font-size: 24px; margin-bottom: 5px; }
        .version { text-align: center; color: #888; font-size: 14px; margin-bottom: 20px; }
        .shortcode-box { background: #2a2a2a; border: 2px dashed #bb86fc; border-radius: 10px; padding: 15px; text-align: center; margin-bottom: 25px; }
        .shortcode-num { font-family: monospace; font-size: 32px; font-weight: bold; color: #03dac6; display: block; margin-top: 5px; }
        .apk-item { background: #1e1e1e; padding: 20px; border-radius: 8px; margin-bottom: 15px; border: 1px solid #333; }
        .btn { display: block; background: #bb86fc; color: #000; padding: 14px; text-align: center; text-decoration: none; font-weight: bold; border-radius: 4px; }
        .footer { text-align: center; font-size: 11px; color: #555; margin-top: 40px; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Downloads</h1>
        <div class="version">Latest Release: $LATEST_TAG</div>
        <div class="shortcode-box">
            <span style="color:#aaa;font-size:12px;text-transform:uppercase;">Downloader Code</span>
            <span class="shortcode-num">$SHORTCODE</span>
        </div>
EOF

for apk in "$OUTPUT_DIR"/*.apk; do
    [ -e "$apk" ] || continue
    FILENAME=$(basename "$apk")
    cat <<EOF >> "$INDEX_FILE"
        <div class="apk-item">
            <span style="font-weight:bold;display:block;margin-bottom:12px;">$FILENAME</span>
            <a href="latest/$FILENAME" class="btn">DOWNLOAD APK</a>
        </div>
EOF
done

echo "<div class='footer'>Auto-generated from GitHub Assets<br>$(date)</div></div></body></html>" >> "$INDEX_FILE"

# 7. Finalize and Notify
echo "$LATEST_TAG" > "$LAST_VERSION_FILE"

if [[ "$PUSH_TOKEN" != "YOUR_APP_TOKEN" ]]; then
    curl -s \
      --form-string "token=$PUSH_TOKEN" \
      --form-string "user=$PUSH_USER" \
      --form-string "title=Update Complete" \
      --form-string "message=Version $LATEST_TAG is live. $APK_COUNT architectures updated." \
      https://api.pushover.net/1/messages.json > /dev/null
fi

echo "--- Update Finished: $(date) ---"
