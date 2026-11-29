# Competitor Deep Dive: Mobile Snagging, Audit & Punch List Apps

> **Target Sector:** iOS Field Inspection, Punch Lists, Snagging, and Safety Audits  
> **Date:** November 2026  
> **Prepared for:** SiteFlow AI Product & Engineering Strategy  

---

## Executive Summary

The four direct App Store competitors identified represent the **dominant utility tier** of construction inspection software on iOS:

1. **Site Audit Pro** (Veam Studios | `id430234732` | Launched ~2011) – The original market-defining utility.
2. **Site Audit – Punch & Snag Lists** (Plainside Labs | `id1530801554`) – The modern minimalist clone.
3. **Site Report Pro** (Chris White | `id1246734455` | Launched ~2017) – The power-reporting utility (40 PDF themes + Excel export).
4. **Snag List – Audit Reporter** (Boluga | `id1512132992`) – The freemium-to-subscription entry.

### The Universal Market Truth:
All four applications are **"dumb, offline photo taggers with PDF renderers."** They have dominated the App Store because they provide reliable offline operation without requiring an enterprise contract (unlike Procore or Fieldwire). 

However, **they all share the exact same fatal friction point:** every defect requires 45–90 seconds of manual typing on a 6-inch phone screen with work gloves on. None possess speech intelligence, semantic understanding, or cross-trade synthesis.

---

## Detailed Competitor Profiles

---

### 1. Site Audit Pro
* **Developer:** Veam Studios
* **App Store ID:** [`id430234732`](https://apps.apple.com/ca/app/site-audit-pro/id430234732)
* **Pricing Model:**
  * **Core App:** ~$12.90 – $14.99 USD one-time purchase.
  * **Optional "Site Audit Pro Cloud":** $9.99/mo or $59.99/year (7-day free trial).
* **Core Value Proposition:** Fast, standardized issue logging with photo markup and clean PDF/CSV export.

#### Key Features:
* **Issue Logging:** Manual text title, comments, assignee, status, and GPS location.
* **Photo Markup:** Direct in-app markup with arrows, shapes, text, and highlighter pens.
* **Terminology Customization:** Swap terms (e.g., "Issue" vs. "Snag" vs. "Defect" vs. "Item").
* **8 Standard PDF Layouts & CSV Export:** Basic tabular and photo-grid report formats.
* **Cloud Add-on:** Web browser editor for typing back in the office, cross-device sync, and multiple photos per issue (base app restricts multi-photo attachments).

#### Critical Weaknesses & User Complaints:
* **No Voice / Heavy Manual Typing:** Requires continuous typing on mobile, which field inspectors hate doing on dusty job sites.
* **Multi-Photo Behind Paywall:** The base one-time app only allows one image per snag; multi-photo requires the ongoing cloud subscription.
* **Rigid Workflow:** Bulk editing and rearranging projects is clumsy; project file transfers between crew members frequently fail or corrupt.
* **Zero Cognitive Ability:** It cannot detect urgency, OSHA violations, or trade dependencies.

---

### 2. Site Audit – Punch & Snag Lists
* **Developer:** Plainside Labs
* **App Store ID:** [`id1530801554`](https://apps.apple.com/ca/app/site-audit-punch-snag-lists/id1530801554)
* **Pricing Model:**
  * **Freemium Download:** 1 project or limited snags for free.
  * **Pro Unlock:** ~$9.99 – $19.99 one-time in-app purchase.
* **Core Value Proposition:** Modern, streamlined visual interface for quick defect tracking and PDF generation.

#### Key Features:
* **Status Lifecycle:** Tracks items through distinct stages: *Open* ➔ *In Progress* ➔ *Resolved*.
* **Location Pin Dropping:** Drop visual pins on site plan screenshots or area photos.
* **Photo Annotation:** Quick scribble/arrow defect markup.
* **Clean PDF Generation:** Branded PDF reports with sign-off fields.

#### Critical Weaknesses & User Complaints:
* **Feature Parity Lag:** Lacks deep filtering and customizable terminology found in older tools.
* **Pure Form Clicking:** User must navigate 4 to 6 separate form fields per defect (Location, Trade, Assignee, Due Date, Description).
* **No Web / Desktop Companion:** Mobile-only constraint.

---

### 3. Site Report Pro – Punchlist App
* **Developer:** Chris White (Site Report Pro Ltd)
* **App Store ID:** [`id1246734455`](https://apps.apple.com/ca/app/site-report-pro-punchlist-app/id1246734455)
* **Pricing Model:**
  * **Free Tier:** Up to 3 projects, 6 issues each.
  * **Pro Unlock:** ~$19.99 – $29.99 one-time purchase (No recurring subscription).
* **Core Value Proposition:** Best-in-class report styling (40 PDF themes) and Excel (XLSX) exports.

#### Key Features:
* **Multi-Photo Support:** Up to 8 high-res photos per defect (with image blurring for sensitive areas and full annotation).
* **Batch Photo Ingestion:** Select 10 photos from camera roll and automatically spawn 10 defect items.
* **40 Formatted PDF Themes + XLSX (Excel) Export:** Allows commercial contractors to send data directly into spreadsheet estimation and procurement workflows.
* **Digital Signatures:** On-screen sign-off capture from superintendent, client, and subcontractor.

#### Critical Weaknesses & User Complaints:
* **#1 User Complaint – No Desktop / Mac Companion:** Users complain bitterly about being trapped on an iPad or iPhone to edit 150-item inspection reports.
* **Manual Bulk Categorization:** Even with batch photo import, users still have to open each item individually to type descriptions and select trades.
* **Zero Audio / Voice Capture:** Strictly typing-based.

---

### 4. Snag List – Audit Reporter
* **Developer:** Boluga
* **App Store ID:** [`id1512132992`](https://apps.apple.com/ca/app/snag-list-audit-reporter/id1512132992)
* **Pricing Model:**
  * **Free Download:** Allows capturing data locally.
  * **Subscription Paywall:** Recurring monthly/annual subscription to print, email, or export un-watermarked PDFs.
* **Core Value Proposition:** Clean iOS-native design for homeowners, private certifiers, and small remodelers.

#### Key Features:
* **Simple Defect Cards:** Title, notes, photo, assignee, date.
* **Markup Toolbox:** Highlight boxes, arrows, text, and pens.
* **Backup & Restore:** Local file / iCloud project backup.

#### Critical Weaknesses & User Complaints:
* **Aggressive Subscription Paywall:** Heavy backlash in user reviews for requiring an ongoing subscription simply to export standard PDF files.
* **Consumer-Grade Limitations:** Lacks the enterprise trade breakdown, CSV outputs, and speed required for multi-floor commercial walkthroughs.

---

## Feature Comparison Matrix

| Feature / Capability | Site Audit Pro | Site Audit (Plainside) | Site Report Pro | Snag List (Boluga) | **SiteFlow AI** |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Data Entry Method** | Manual Keyboard | Manual Keyboard | Manual Keyboard | Manual Keyboard | **4s Voice Burst (Hands-Free)** |
| **Glove-Friendly PPE Walk** | ❌ No | ❌ No | ❌ No | ❌ No | **✅ Yes (Single-Tap Voice)** |
| **Offline Operation** | ✅ Yes | ✅ Yes | ✅ Yes | ✅ Yes | **✅ Yes (100% On-Device Foundation)** |
| **Automatic Trade Classification** | ❌ No | ❌ No | ❌ No | ❌ No | **✅ Yes (On-Device Local AI)** |
| **Automatic Severity Grading** | ❌ No | ❌ No | ❌ No | ❌ No | **✅ Yes (Low / Med / High / Critical)** |
| **Cross-Trade Conflict Detection** | ❌ No | ❌ No | ❌ No | ❌ No | **✅ Yes (Cloud Gemini 2.0 Flash)** |
| **Executive Synthesis Report** | ❌ No | ❌ No | ❌ No | ❌ No | **✅ Yes (Systemic Root-Cause AI)** |
| **Photo Markup / Annotations** | ✅ Yes | ✅ Yes | ✅ Yes (Up to 8) | ✅ Yes | 🔄 *Roadmap* |
| **PDF Export** | ✅ Yes | ✅ Yes | ✅ Yes (40 themes) | ✅ (Paywalled) | **✅ Yes (Certified PDF)** |
| **Excel / CSV Export** | ✅ CSV | ❌ No | ✅ XLSX | ❌ No | 🔄 *Recommended Priority* |
| **Marginal AI API Cost** | \$0 | \$0 | \$0 | \$0 | **\$0.00 On-Device / Pennies Cloud** |

---

## Strategic Opportunities: How SiteFlow Can Leapfrog All Four

### 1. The "Kill Shot": Elimination of Mobile Typing
The average inspection has 40–80 defects. Across all four competitors, that requires tapping into **~240 form fields** on a phone screen.
* **Our Edge:** SiteFlow reduces 80 manual typing events to **80 quick voice notes** (`"Crack in drywall above door frame unit 304, needs tape and mud, priority medium"`).
* **Optimization Action:** Ensure speech recognition handles noisy background environments (construction saws, generators) via on-device noise filtering or Apple's latest speech models.

### 2. High-Impact Parity Features to Adopt Immediately
* **Excel / CSV Export (Inspired by Site Report Pro & Site Audit Pro):**
  * *Why:* General Contractors and Subcontractors do not just want PDFs—they want raw data in Excel to import into Procore, build punch-list spreadsheets, and assign work orders.
  * *Action:* Add a 1-tap **Export to CSV / XLSX** option alongside the Certified PDF.
* **Multi-Photo Evidence (1–4 Photos per Defect):**
  * *Why:* Site Report Pro won praise by allowing multiple photos (e.g., wide context shot + macro defect shot). Site Audit Pro was criticized for paywalling this behind a \$60/yr subscription.
  * *Action:* Allow up to 3 photos per snag (Context, Close-up, and After/Resolved).
* **Photo Markup (Arrows & Circles):**
  * *Why:* Inspectors want to circle a pinhole leak or draw an arrow to an ungrounded junction box.
  * *Action:* Add lightweight `PencilKit` drawing overlay on captured defect photos.

### 3. Monetization Strategy to Beat the Market
* Competitors either charge an annoying recurring subscription for basic PDF generation (Boluga: \$30–\$60/yr) or are stuck with outdated one-time \$15 apps with no ongoing development.
* **SiteFlow Advantage:**
  * **Free / Indie Tier:** Free on-device speech capture + unlimited standard PDF export (displaces Site Audit Pro and Boluga completely).
  * **Pro / Cloud AI Tier (\$19–\$29/mo):** Multi-project sync, Cloud Gemini cross-trade analysis, subcontractor dispatch drafting, and building code compliance verification.
