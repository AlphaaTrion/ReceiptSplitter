<div align="center">

<img src="assets/app_logo.png" alt="Bill Split Logo" width="110" />

# Bill Split

**Scan receipts, assign items, split tax & tip fairly, and track group tabs — 100% offline.**

[![Latest Release](https://img.shields.io/github/v/release/AlphaaTrion/ReceiptSplitter?color=10B981&label=Release&style=for-the-badge)](https://github.com/AlphaaTrion/ReceiptSplitter/releases/latest)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white&style=for-the-badge)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-34D399?style=for-the-badge)](#download)
[![Offline First](https://img.shields.io/badge/100%25-Offline%20%26%20Private-6366F1?style=for-the-badge)](#features)

[Download Android APK](https://github.com/AlphaaTrion/ReceiptSplitter/releases/latest) &nbsp;·&nbsp; [Promo Videos](#promo-videos) &nbsp;·&nbsp; [Live Demo](#demo) &nbsp;·&nbsp; [Screenshots](#screenshots) &nbsp;·&nbsp; [Features](#features) &nbsp;·&nbsp; [Run Locally](#local-development)

</div>

---

## Overview

**Bill Split** is a fast, privacy-first Flutter app for splitting restaurant bills, group trips, and shared expenses without accounts, ads, or cloud lock-in. Snap or upload a receipt to extract items with on-device OCR, tap to assign items to each person, and let Bill Split calculate proportional tax, tip, and minimal settlement payments automatically.

---

## Promo Videos

<table>
  <tr>
    <td align="center" width="66%">
      <a href="https://alphaatrion.github.io/ReceiptSplitter/?video=trailer">
        <img src="docs/promo/launch-trailer-thumb.jpg" alt="Watch Bill Split Launch Trailer (1080p)" width="540" />
      </a><br />
      <sub><b>Launch Trailer (16:9 · 1080p · 21s)</b><br />On-device OCR, animated charts, Couples Mode, one-tap payments &amp; Mark Settled · <a href="https://alphaatrion.github.io/ReceiptSplitter/?video=trailer">Watch in Browser</a> · <a href="https://github.com/AlphaaTrion/ReceiptSplitter/raw/main/docs/promo/launch-trailer.mp4">Download MP4</a></sub>
    </td>
    <td align="center" width="34%">
      <a href="https://alphaatrion.github.io/ReceiptSplitter/?video=reel">
        <img src="docs/promo/social-reel-thumb.jpg" alt="Watch Bill Split Vertical Social Reel (9:16)" width="172" />
      </a><br />
      <sub><b>Social Reel (9:16 · 1080×1920 · 18s)</b><br />Couples Mode, Venmo/Cash App/PayPal/Zelle &amp; Mark Settled · <a href="https://alphaatrion.github.io/ReceiptSplitter/?video=reel">Watch in Browser</a> · <a href="https://github.com/AlphaaTrion/ReceiptSplitter/raw/main/docs/promo/social-reel.mp4">Download MP4</a></sub>
    </td>
  </tr>
</table>

<p align="center"><sub>Promo videos built with <a href="https://github.com/latent-spaces/brag">/brag</a> · Music by <a href="https://ende.app/en">Sascha Ende</a> (CC BY 4.0) · SFX by <a href="https://kenney.nl/">Kenney</a> (CC0)</sub></p>

---

## Demo

<div align="center">
  <img src="docs/screenshots/demo.gif" alt="Bill Split Animated Walkthrough" width="300" /><br />
  <sub>Staggered entrance · Smooth dark/light theme cross-fade · Interactive Ring, Diverging Balance &amp; Area Trend charts</sub>
</div>

---

## Screenshots

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/home_light.png" alt="Home Screen (Light Mode)" width="240" /><br />
      <sub><b>Home (Light Mode)</b><br />Quick-launch dashboard for scanning, group tabs, profiles, and tools</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/home_dark.png" alt="Home Screen (Dark Mode)" width="240" /><br />
      <sub><b>Home (Dark Mode)</b><br />Material 3 dark surfaces with smooth 300ms theme cross-fade</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/assign_items.png" alt="Assign Items Screen" width="240" /><br />
      <sub><b>Assign Items</b><br />Tap people per item with live progress bar and per-person share</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/summary_dark.png" alt="Split Summary Screen" width="240" /><br />
      <sub><b>Split Summary</b><br />Interactive animated ring chart, Couples Mode, and glowing share bars</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/group_split_detail.png" alt="Group Splits Detail Screen" width="240" /><br />
      <sub><b>Group Splits &amp; Balances</b><br />Diverging owes/owed chart, settlement plan, and undoable deletes</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/person_totals.png" alt="Person Totals Analytics Screen" width="240" /><br />
      <sub><b>Spending Analytics</b><br />Animated ring chart and interactive drag-to-scrub spending trend</sub>
    </td>
  </tr>
</table>

---

## Features

### Receipt Scanning & Fair Splitting
- **On-Device OCR:** Capture a photo or upload from your gallery using Google ML Kit text recognition to automatically parse line items, prices, and tax.
- **Multi-Receipt Merging:** Combine multiple receipts into a single split.
- **Flexible Item Assignment:** Assign items to one or multiple people, split all evenly in one tap, or enter bills manually when there is no receipt.
- **Proportional Tax & Tip:** Tax and tip (preset percentages, custom amount, or tip-on-total) are distributed proportionally to each person's subtotal.
- **Couples Mode:** Combine paired totals into a single line item on the summary screen.

### Group Splits, Payments & Settling Up
- **Multi-Expense Tabs & Total Spend:** Track trips, dinners, and household expenses across multiple transactions from saved receipts or manual entries, with live **Total Spend** on every group card and detail header.
- **Couples Mode (Receipts & Group Splits):** Merge 2+ members into a single combined balance, settlement plan, and export — persisted locally per group split.
- **One-Tap Payment Links:** Launch **Venmo**, **Cash App**, **PayPal**, or your configured **Zelle Bank App** (Chase, Bank of America, Wells Fargo, Citi, Capital One, U.S. Bank, PNC, TD Bank, Truist, Navy Federal, Discover, Ally, or custom) directly from any settlement row with per-person handles stored locally.
- **Mark Settled & Settled Badges:** Record settlements in one tap with 6-second **Undo**, `SETTLED` ledger badges (without inflating group spend), and green **Settled** indicators across Group Splits and Split History.
- **Accidental-Delete Protection:** Swiping to delete a transaction or deleting an entire group split shows a 6-second **Undo** SnackBar that restores the split and all its shares.
- **Branded PDF, Chat & Backup Exports:** Share an emerald PDF summary (KPI strip, balance bars, settlement cards with payment handles, and expense ledger), a chat-ready text summary for WhatsApp/iMessage/SMS, or a `.billsplit` backup file.

### Interactive Charts & Polished Motion UI
- **Custom Animated Charts:** Native Flutter `CustomPainter` visualizations including interactive tap-to-inspect **Ring Charts**, drag-to-scrub **Area Trend Charts**, **Glowing Progress Bars**, and zero-centered **Diverging Balance Charts**.
- **Fluid Navigation & Tactile Feel:** Smooth fade-slide route transitions, staggered entrances, animated count-up totals, light haptic feedback, and full Light & Dark Material 3 themes.

### Offline & Privacy-First
- **No Accounts Required:** All receipts, profiles, history, and group splits are stored locally on your device using SQLite (`sqflite`) and `SharedPreferences`.
- **Multi-Currency Support:** Choose from 25+ currencies and customize your default tip percentage in Settings.

---

## Download

Grab the latest pre-built Android APK from the [**GitHub Releases**](https://github.com/AlphaaTrion/ReceiptSplitter/releases/latest) page:

1. Open the [latest release](https://github.com/AlphaaTrion/ReceiptSplitter/releases/latest) on your Android device.
2. Download `BillSplit-v1.4.0.apk`.
3. Tap the downloaded file to install (allow *Install from unknown sources* if prompted).

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| Framework | Flutter (Material 3) & Dart |
| State Management | `provider` |
| Local Storage | `sqflite` (SQLite) & `shared_preferences` |
| On-Device OCR | `google_mlkit_text_recognition` & `image_picker` |
| Charts & Motion | Native Flutter `CustomPainter` & `AnimationController` |
| Export & Sharing | `pdf`, `share_plus`, `file_picker` |

---

## Local Development

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.11.1`)
- Android Studio / Android SDK (for Android builds) or Xcode (for iOS builds)

### Setup & Run
```bash
git clone https://github.com/AlphaaTrion/ReceiptSplitter.git
cd ReceiptSplitter
flutter pub get
flutter run
```

### Run Tests & Static Analysis
```bash
flutter analyze
flutter test
```

### Build Release APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Project Structure

```text
lib/
├── main.dart                 # App entry point, Material 3 themes & route transitions
├── models/                   # ReceiptItem, Profile, SplitHistory, GroupSplit, Currency
├── providers/                # ChangeNotifier state for receipts, profiles, history, group splits, settings
├── services/                 # SQLite database, ML Kit OCR parser, balance/settlement engine, PDF share
├── screens/                  # Home, Review, Assign, Tip Calculator, Summary, Group Splits, History, Analytics, Settings
└── widgets/                  # Animated charts, motion widgets, and person avatars
```
