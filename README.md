<p align="center">
  <img src="icon-1024.png" width="120" alt="SpaceCheck app icon">
</p>

<h1 align="center">SpaceCheck</h1>

<p align="center">Storage analyzer for this app's own sandbox | SwiftUI and Liquid Glass | folder sizes, category chart, largest files, and one-tap cache clearing.</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-iOS%2017%2B-0E7490" alt="Platform: iOS 17+">
  <a href="https://github.com/c12n/spacecheck/releases/latest"><img src="https://img.shields.io/github/v/release/c12n/spacecheck?label=Latest%20release&color=0E7490" alt="Latest release"></a>
  <a href="https://github.com/c12n/spacecheck/releases"><img src="https://img.shields.io/github/downloads/c12n/spacecheck/total?label=Downloads&color=0E7490" alt="Downloads"></a>
  <img src="https://img.shields.io/github/license/c12n/spacecheck?color=0E7490" alt="License: MIT">
</p>

<p align="center">
  📥 <a href="https://github.com/c12n/spacecheck/releases/latest"><b>Download v1.0</b></a> | 🧭 <a href="#-how-it-works"><b>How it works</b></a> | ❓ <a href="#-faq"><b>FAQ</b></a> | 🐛 <a href="https://github.com/c12n/spacecheck/issues"><b>Report an issue</b></a>
</p>

`v1.0` | First release | sandbox folder scan, Swift Charts category donut, largest files list, cache and tmp clearing with freed-space report, device free and total space, and iCloud container size when the install has one.

---

## 🌟 Features

| **Sandbox folder scan**<br>Documents, Library, Library/Caches, Application Support, and tmp, each with size and file count. Only this app's own sandbox is measured. | **Category donut chart**<br>Images, Video, Audio, Documents, Archives, App data, and Other, charted with Swift Charts and listed with exact sizes. |
| :--- | :--- |
| **Largest files**<br>The 20 biggest files in the sandbox with full paths, so the space hog is never a mystery. | **Clear Caches and tmp**<br>One tap with a confirmation showing how much will be freed, then a report of what actually came back. |
| **Device storage**<br>Free and total device space from filesystem attributes, with a usage bar and this app's share next to it. | **iCloud container**<br>If the install has an iCloud ubiquity container, its size is measured too. If not, the app says so plainly instead of guessing. |
| **Liquid Glass UI**<br>SwiftUI with Liquid Glass cards on iOS 26 and later, material fallback on earlier versions. | **Private by design**<br>No accounts, no analytics, no network calls, and no reading of any other app's data. Public APIs only. |

---

## 🧭 How It Works

SpaceCheck walks its own sandbox folders with FileManager, sums allocated file sizes, and groups them by folder and by file category. Overlapping folders (Library contains Caches and Application Support) are de-duplicated by path so totals never double count. Device capacity comes from filesystem attributes, and the iCloud figure comes from the app's ubiquity container when one exists.

---

## 📋 Requirements

- An iPhone or iPad on iOS 17 or later
- A sideloading tool (Feather, AltStore, SideStore, or Sideloadly) or a Mac with Xcode to install the app
- Optional: an iCloud-enabled signing profile if you want the iCloud container measurement

---

## 🚀 Installation

1. Download the `.ipa` from the [latest release](https://github.com/c12n/spacecheck/releases/latest). It is unsigned.
2. Sign and install it with your sideloading tool of choice.
3. Open SpaceCheck. The first scan runs by itself.

### Building from source

Open `SpaceCheck.xcodeproj` in Xcode, pick your signing team, and build. The app target is `SpaceCheck` (bundle `com.c12n.spacecheck`), iOS 17+.

---

## ❓ FAQ

**Why is the sandbox almost empty?**
Because it measures only its own sandbox, and a fresh install has little in it. That is the honest number for this app. iOS does not let any app measure another app's storage with public APIs.

**What does Clear actually delete?**
The contents of Library/Caches or tmp inside this app's sandbox. The folders themselves stay, and the app may recreate cache files as needed. Documents and Application Support are never offered for clearing.

**Why does iCloud say not available?**
The install has no ubiquity container, usually because the signing profile has no iCloud capability. Sign with an iCloud-enabled profile and the size appears.

---

## ⚖️ License

MIT, see [LICENSE](LICENSE). Copyright (c) 2026 c12n Apps.
