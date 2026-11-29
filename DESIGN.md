---
name: SiteFlow Scuderia Precision Design System
description: Ultra-sleek, minimal, high-end Italian supercar-inspired glassmorphism for offline-first inspection telemetry.
themes:
  dark:
    bg-canvas: "#060709" # Matte Carbon Void
    bg-glass: "rgba(12, 14, 18, 0.92)" # Smoked Titanium Glass
    border-glass: "rgba(255, 255, 255, 0.18)" # Specular Chamfer Hairline
    text-primary: "#F9FAFB" # Laser Etched Crisp White
    text-secondary: "#717B8A" # Anodized Titanium Slate
    rosso-corsa: "#FF1A38" # Incandescent Scuderia Red
    rosso-corsa-glow: "rgba(255, 26, 56, 0.45)"
  light:
    bg-canvas: "#F4F5F8" # Alabaster Porcelain
    bg-glass: "#FFFFFF" # Pure White Glaze
    border-glass: "rgba(0, 0, 0, 0.06)"
    text-primary: "#0D131F"
    text-secondary: "#64748B"
    rosso-corsa: "#E80D29"
colors:
  rosso-corsa: "#FF1A38"
  modena-amber: "#FFAA00"
  verde-corse: "#00E676"
---

# SiteFlow: Scuderia Precision & Cognitive Silence Design System

> **Aesthetic Doctrine:** Sitting inside a modern Ferrari cockpit (SF90 Stradale / 296 GTB).  
> **Materials:** Matte Carbon Obsidian (`#060709`) + Smoked Titanium Glass (`.ultraThinMaterial`) + Incandescent Rosso Corsa (`#FF1A38`) + Specular Chamfer Hairlines.  
> **Philosophy:** Surgical minimalism, zero decorative clutter, visceral speed, glove-tactile instrumentation.

---

## 1. Cockpit Instrumentation Hierarchy

1. **Digital Tachometer Site Clearance Gauge (`CanvasGaugeView`):**
   - Fine-calibrated perimeter tick marks (`lineWidth: 1.5, dash: [1.5, 4.5]`).
   - Luminous Rosso Corsa sweep arc with an incandescent leading-edge glow.
   - High-precision monospaced telemetry percentage (`20%`, `100% CLEAR`).

2. **Manettino Cockpit HUD (`TelemetryHUDView`):**
   - Modeled after the Ferrari steering wheel Manettino drive-mode selector:
     - `● LOCAL AI ACTIVE` with illuminated Verde Corse micro-LED.
     - `DEAD-ZONE` vs `HYBRID` knurled drive-mode toggle (Scuderia Amber vs Titanium).
     - Titanium knurled Sun/Moon theme dial.

3. **Supercar Defect Telemetry Cards (`DefectCardView`):**
   - **Left Machined Laser Accent:** 3.5pt recessed glowing groove (Rosso Corsa for Critical Safety, Modena Amber for High, Verde Corse for Resolved).
   - **Carbon Trade Badges:** Compact CNC-style pills with 0.5pt specular borders (`[ ⚡ ELECTRICAL ]`).
   - **Aerospace Directive Protocol:** High-contrast recessed container with `// DIRECTIVE PROTOCOL` micro-header.
   - **Tactile Cockpit Push-Button:** Concentric starter-ring checkmark button that illuminates solid Verde Corse with an electric checkmark.

4. **Transmission Tunnel Floating Console (`FloatingNavbar`):**
   - Sculpted dark carbon capsule (`#040507`) hovering 20pt above the bottom display edge.
   - Red ground-effect halo ambient underglow (`rgba(255, 26, 56, 0.14)`).
   - **Engine Start/Ignition Button (`[ 🎙️ LOG SNAG ]`):**
     - Gloss Rosso Corsa gradient with top specular bevel highlight and drop shadow.
     - Heavy haptic feedback on press.
   - Flanked by symmetrical machined aluminum switches (`[ 🚶 WALK ]` and `[ 🏢 SITES ]`).

5. **Glove-Friendly Launch Control Modal (`CaptureDefectSheet`):**
   - Concentric acoustic radar with real-time sweep.
   - Rosso Corsa engine start button with titanium bevel ring.
   - Live transcription stream with glowing `LIVE` indicator.
   - High-impact `[ ⚡ ANALYZE & LOG SNAG ]` action bar.

5. **Linear-Style Trade Filter Chips:**
   - Title case (`All 3`, `Plumbing 1`, `Electrical 1`, `Drywall 1`).
   - Selected chip features vibrant crimson capsule with counter badge; inactive chips feature translucent glass with subtle specular borders.

---

## 2. Dual-Engine Light & Dark Materials

- **Dark Mode (Subterranean Obsidian):**
  - Base Canvas: `#040406` (deep void).
  - Surface Glass: Smoked obsidian `.ultraThinMaterial` with top-to-bottom specular hairline (`rgba(255,255,255,0.14)` to `rgba(255,255,255,0.04)`).
  - Typography: Pure crisp `#F8FAFC` primary, neutral slate `#94A3B8` secondary.

- **Light Mode (Sunlight Porcelain):**
  - Base Canvas: Architectural alabaster `#F4F5F8` (prevents sunlight glare).
  - Surface Glass: Pure white porcelain cards with subtle 10pt diffuse elevation shadow (`rgba(15, 23, 42, 0.04)`) and `0.8pt` crisp border.
  - Typography: Deep ink slate `#0F172A` with 14:1 contrast ratio.

---

## 3. Spatial Floating Navigation Architecture

- **Floating Glass Top Navbar:**
  - Pinned frosted glass header (`.ultraThinMaterial` + 0.5pt hairline border) housing project identity, audit export, and unified mode switch.
  - Zero robotic filler text; pure high-signal identity.
- **Centered Floating Navigation Capsule:**
  - Ultra-compact, symmetric glass dock hovering above the bottom edge housing just the primary tabs: `[ 🚶 Walk ]` and `[ 🏢 Sites ]`.
- **Dedicated Bottom-Right Floating Action Button (FAB):**
  - Placed independently in the bottom-right corner (`padding(.trailing, 20)`).
  - Maximizes single-handed ergonomics: site inspectors can trigger dictation instantly with their right thumb without altering grip.
  - 52pt machined outer bevel + 48pt incandescent Rosso Corsa ignition core (`mic.fill`).

---

## 4. Text Elimination & High-Signal Hierarchy

- **Purged Robotic Jargon**: Eliminated filler like `// DIRECTIVE PROTOCOL` and `SCUDERIA PROTOCOL`.
- **Punchy 3-5 Word Titles**: Defects are summarized as human site notes (`Exposed Romex Wire`, `Water Line Condensation`, `Drywall Stress Crack`).
- **50% Higher Card Density**: Card heights reduced from 170pt to 85pt by removing heavy nested boxes, allowing superintendents to scan 4+ issues at a glance without scrolling.

---

## 5. Noise Elimination, Intuition & Responsive Layout Doctrine

1. **Visual Over Textual ("Jo Dikhta Hai Wo Bikta Hai")**:
   - Communicate state, hierarchy, and defect classification through visual geometry, color semantics, and iconography before using prose.
   - Text must be sparse, punchy, and functional. If a screen requires explanatory paragraphs or disclaimers, the UX is broken.

2. **Responsive Component Hygiene & Zero Truncation**:
   - Every button, label, pill, and card must dynamically adapt to screen widths from iPhone SE to iPhone 16 Pro Max.
   - No clipped button text, overflowing cards, or awkward single-word wrapping. All button touch targets must be >= 44x44pt.

3. **Cognitive Silence (Anti-Noise)**:
   - Eliminate novelty decorations, stacked container borders, heavy sample chips, and nested cards.
   - Every element must justify its presence against one question: *Does this make the user pause and ask what it is or why it is here?* If yes, remove it.

4. **Human-Authored Reality (Anti-AI Slop)**:
   - Voice transcriptions and auto-filled directives must read like code-compliant engineering field notes written by a seasoned superintendent, not an AI chatbot.
   - Zero generic filler phrases (*"So basically there is a..."*, *"We noticed..."*, *"It appears that..."*). Pure actionable directives.
