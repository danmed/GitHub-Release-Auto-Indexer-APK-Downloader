# GitHub Release Auto-Indexer & APK Downloader

A lightweight Bash script designed to monitor a GitHub repository for new releases, download specific assets (specifically targeted at Android APKs inside `.tar.gz` archives), and generate a mobile/TV-friendly HTML index page.

Perfect for use with the **AFTVnews Downloader** app on Fire TV and Android TV devices.

## 🚀 Features

* **Version Tracking:** Only downloads and updates when a new version tag is detected on GitHub.
* **Smart Extraction:** Automatically extracts archives and hunts for `.apk` files, regardless of internal folder structure.
* **Architecture-Aware Renaming:** Renames generic internal filenames (like `plezy.apk`) to match the specific architecture of the GitHub asset (e.g., `plezy-android-arm64-v8a.apk`).
* **Auto-Generated Web Portal:** Creates a clean, dark-mode HTML page with a prominent display of your **Downloader Shortcode**.
* **Android TV Optimized:** Large touch/remote-friendly buttons and high-contrast UI.
* **Instant Notifications:** Integrates with **Pushover** to alert your Android device the second an update is deployed.
* **Robust Logging:** Maintains an execution log for easy troubleshooting.

## 🛠️ Prerequisites

* **jq:** A lightweight command-line JSON processor.
    ```bash
    sudo apt install jq
    ```
* **curl:** Used for API calls and file downloads.
* **Web Server:** (Nginx or Apache) to host the generated HTML and APK files.

## 📦 Installation

1.  **Clone or download** the script to your server (e.g., `/root/graiad.sh`).
2.  **Make it executable:**
    ```bash
    chmod +x /root/graiad.sh
    ```
3.  **Configure the variables** at the top of the script:
    * `REPO`: The `owner/name` of the GitHub repository.
    * `WEB_ROOT`: Where your web server hosts files (e.g., `/var/www/html/graiad`).
    * `SHORTCODE`: Your AFTVnews Downloader shortcode (e.g., `9982861`).
    * `PUSH_TOKEN` / `PUSH_USER`: Your Pushover credentials.

## ⏰ Automation (Crontab)

To check for updates automatically once a day at 1:00 AM GMT, add the following to your root crontab (`crontab -e`):

```cron
0 1 * * * /bin/bash /root/plezy.sh >> /var/log/plezy_updater.log 2>&1
