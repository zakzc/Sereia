# Spec: Sereia — Mermaid Visualizer for macOS

Version 3 of the spec. Open questions resolved: storage is local only (no iCloud), the app is for local use, and macOS 26 is the minimum.

## 1. Overview
**Sereia** is a native macOS app (SwiftUI) for writing Mermaid code, seeing it rendered live on a canvas, and keeping up to 50 saved diagrams on the Mac. It works fully offline, with no account, no watermark, and no server.

**Target:** macOS 26+, Swift 6, SwiftUI, App Sandbox enabled. The macOS 26 minimum is what makes Liquid Glass available (see section 4).

**Distribution:** local use only. No App Store, notarization, or paid developer account is needed, and no iCloud or other cloud capability is used.

**Design references:**
- *Mermaid Live Editor (mermaid.live)*: the editor model of code panel, config panel, live diagram, and shareable state. (Note: its page is a client-rendered app, so the layout was taken from general knowledge, not from fetching the page.)
- *mermaidviewer.com*: live preview with no render button, templates, auto-save, syntax-error help, and export with size, DPI, theme, and background controls. Its paid limits (watermark, low-resolution PNG, 3 free diagrams) are things Sereia does not copy.
- *Freeform (Apple)*: a gallery of board thumbnails, then an open canvas with floating glass controls and a minimal toolbar. This sets the Mac look and feel.

## 2. Mermaid Support

### 2.1 Diagram types
All types supported by the bundled Mermaid version, including newer and beta ones. Anything Mermaid can render, Sereia can render.

| Group | Types |
|---|---|
| Core | Flowchart, Sequence, Class, State, Entity Relationship, User Journey, Gantt, Pie, Mindmap, Timeline, Git graph |
| Extended | Quadrant chart, Requirement, C4, Sankey, XY chart, Block, Packet, Kanban, Architecture, Radar, Treemap |
| Optional add-on | ZenUML (separate package; decide in M4) |

The list follows the bundled version. The supported-types list in the app is generated from what the bundled Mermaid reports, rather than hard-coded.

### 2.2 Extended Mermaid features
"Extended Mermaid" means the features beyond the basic syntax, as listed here (confirmed).

- **Frontmatter and config:** YAML frontmatter (`title`, `config`, `themeVariables`) and `%%{init: ...}%%` directives are honored.
- **Look:** `classic` and `handDrawn` looks.
- **Layout engines:** `dagre` (default) and **ELK** (bundled `@mermaid-js/layout-elk`) for large or dense graphs, selectable per diagram.
- **Themes:** `default`, `dark`, `forest`, `neutral`, `base` with custom `themeVariables`. The app also offers a theme editor with a few color pickers that writes the variables into the frontmatter.
- **Markdown strings** in node labels, **KaTeX math**, and **Font Awesome icons** in flowcharts.
- **Icon packs** for Architecture diagrams, bundled locally (for example logos and a generic icon set), so no network is needed.
- **Interactions:** `click` links and callbacks are disabled by default for security. Plain URL links open in the default browser after a confirmation.
- **Accessibility metadata:** `accTitle` and `accDescr` are kept and used for VoiceOver.

### 2.3 Rendering rules
- Bundled and pinned Mermaid version, shown in Settings > About. No CDN.
- `securityLevel: strict` by default. A per-diagram opt-in to `loose` may be added later, with a warning.
- A "Mermaid version" note is stored with each export for reproducibility.
- Upgrading the bundled Mermaid is a deliberate task, with a render regression check against a set of sample diagrams.

## 3. Core Features

### 3.1 Library (max 50)
- Each diagram is a "board", shown in the gallery (section 4.2).
- Actions: New, Duplicate, Rename, Delete (with confirmation), Move to a folder/tag (optional), Search by title or content, Favorite.
- Sort by modified date, created date, or name.
- **Limit of 50:** New and Duplicate are disabled at 50, with a message such as "Library full (50/50). Delete a diagram to add another." A counter ("12 of 50") sits at the bottom of the gallery.
- Import also respects the limit. An import that would exceed it is refused or truncated, and the user is told which.
- Deleted diagrams go to a "Recently Deleted" list for 30 days and are then removed automatically. They **do not count** toward the 50, and the counter only shows active diagrams.
- Restoring a deleted diagram needs a free slot. At 50/50, Restore is disabled with the same "Library full" message.
- Storage is local only (see section 5.3). Export is the way to back up or move a diagram.

### 3.2 Editor
- A monospaced code editor with line numbers, undo/redo, and find/replace.
- Mermaid syntax highlighting (diagram keywords, arrows, strings, comments, frontmatter).
- Live preview about 400 ms after typing stops. No render button.
- Errors appear inline below the editor with the line number when Mermaid provides one, and in a small badge on the canvas. The last valid render stays visible.
- Autosave on every change.
- An "Insert template" menu with a starter for each diagram type, and a "Samples" gallery.
- Version history per diagram (last 20 snapshots, restorable). *Nice-to-have, M6.*

### 3.3 Canvas and navigation
- **Zoom:** zoom in, zoom out, Fit, Actual size (100%), and a percentage readout. Range 10%–1000%.
- **Keyboard:** ⌘+ / ⌘− / ⌘0 (100%) / ⌘9 (fit).
- **Trackpad and mouse:** pinch to zoom, ⌘-scroll to zoom, two-finger scroll or click-and-drag to pan. Hand cursor while dragging. Spacebar-drag also pans.
- Double-click to fit.
- A dotted grid background (toggleable), like a Freeform board.
- Zoom and pan are remembered per diagram.
- Optional minimap (later).

### 3.4 Export and sharing
- **SVG**, **PNG** (1x/2x/3x or custom DPI, transparent or solid background, padding), and **PDF**.
- Export the diagram source as `.mmd` and as a Markdown file with a fenced `mermaid` block.
- Copy image (⌘⇧C), copy source, and copy as Markdown.
- Drag the rendered image out of the app.
- Share sheet.
- Import `.mmd`, `.mermaid`, and `.md` (all Mermaid blocks in the file can be imported as separate diagrams, limit permitting).
- Shareable links in the mermaid.live format are **import-only** in v1: pasting a `mermaid.live/edit#pako:...` link creates a diagram from it. This needs a pako (zlib) decoder, and is a convenience, not a core feature.

## 4. UI Design

### 4.1 Principles
- A Mac-native look: standard window, toolbar, sidebar and inspector behavior, SF Symbols, system colors, light and dark mode.
- Freeform-like: content first. The diagram is the hero, and controls float on it in Liquid Glass instead of using fixed chrome.
- Use system components wherever possible. Custom Liquid Glass is used only for the floating canvas controls.

### 4.2 Gallery (home)
- A grid of cards, each with the diagram thumbnail, title, and modified date, like Freeform's board browser.
- Toolbar: New (primary), view toggle (grid/list), sort menu, search field, and an Import button.
- Sidebar (`NavigationSplitView`): All, Favorites, Recently Deleted, and Tags/Folders (optional).
- Footer: "n of 50" counter.
- Context menu on cards: Open, Rename, Duplicate, Favorite, Export, Delete.
- Empty state: a friendly illustration, a "Create your first diagram" button, and the template picker.

### 4.3 Canvas window (editor)
```
┌─────────────────────────────────────────────────────────────┐
│ ● ● ●  ‹ Gallery   Diagram title      [Code] [Layout] [Export] [Share] │  window toolbar
├──────────────┬──────────────────────────────────────────────┤
│              │   · · · · · · · · · · · · · · · · · ·        │
│  Code panel  │   ·          (diagram on canvas)     ·       │
│  (inspector) │   · · · · · · · · · · · · · · · · · ·        │
│              │                                  ┌──────────┐│
│  Config tab  │                                  │ − 100% + ││  floating glass
│              │                                  │ Fit  1:1 ││  zoom controls
└──────────────┴──────────────────────────────────┴──────────┘┘
```
- **Canvas** fills the window. The window toolbar background can be hidden so the canvas extends up to the edge.
- **Code panel:** an inspector or side panel (left or right, user's choice) with two tabs, *Code* and *Config* (frontmatter, theme, look, layout engine), as in mermaid.live. It can be resized and hidden with ⌘⌥I or a toolbar button.
- **Floating zoom controls:** a Liquid Glass capsule at the bottom right with −, percentage, +, Fit, and 100%. Built with `GlassEffectContainer` and `glassEffect`. They fade when idle, if that feels right in testing.
- **Floating status pill** (bottom left): render status ("Rendered", "Error on line 4"), with a click to jump to the error.
- **Toolbar:** back to Gallery, title (editable, with a title menu for Rename, Duplicate, Move), a Layout menu (code only, split, canvas only), Template menu, Export, Share.
- **Full-screen presentation mode:** hides all chrome. Esc exits.

### 4.4 Settings
- General: default theme, follow system appearance, grid on/off, auto-fit on open.
- Editor: font and size, line numbers, wrap lines, debounce delay.
- Rendering: default look, layout engine, security level, icon packs.
- About: Mermaid version.

### 4.5 Menus and shortcuts
Standard File/Edit/View/Window/Help menus. Key shortcuts: ⌘N new, ⌘D duplicate, ⌘E export, ⌘F find in code, ⌘+/−/0/9 zoom, ⌘⇧C copy image, ⌘⌥I toggle code panel, ⌘⇧F full screen.

### 4.6 Accessibility
VoiceOver labels on all controls and a text description of the diagram from `accTitle`/`accDescr`; keyboard-only navigation of the gallery and canvas controls; sufficient contrast in both appearances; Reduce Transparency and Reduce Motion respected (glass falls back to solid materials).

## 5. Architecture

### 5.1 Rendering
- `WKWebView` wrapped in an `NSViewRepresentable`, loading a local HTML shell with the bundled `mermaid.min.js`, ELK layout package, KaTeX, and icon packs.
- The page exposes `render(code, config)`. Swift calls it with `callAsyncJavaScript` and gets back SVG or an error with a line number.
- The web view blocks all network requests and has JavaScript from diagram content disabled via Mermaid's security level. Blocking has three layers: a content rule list (http, https, ws, wss, ftp), a Content Security Policy in the page, and a navigation policy that only allows local files. A self-check (`isNetworkBlocked`) confirms a remote request fails.
- **Sandbox note:** WebKit's web content process does not start in a sandboxed app without the outgoing network connections entitlement (`com.apple.security.network.client`), so the app has it enabled. The app itself makes no network requests; the layers above keep the page offline.
- Pan and zoom are applied in the web layer and driven by an `@Observable` state object in Swift. The canvas grid is drawn natively behind a transparent web view.
- PNG and PDF export use web view snapshot or `createPDF`; SVG export uses the raw SVG string.

### 5.2 Data model
```
MermaidDiagram
  id: UUID
  title: String
  code: String                 // includes frontmatter
  createdAt, modifiedAt: Date
  isFavorite: Bool
  deletedAt: Date?             // Recently Deleted; purged after 30 days
  zoom: Double, panX: Double, panY: Double
  thumbnail: Data?             // small PNG, external storage
  snapshots: [DiagramSnapshot] // optional, M6
```

### 5.3 Storage
**SwiftData, local store only** (in the app's sandbox container).
- No iCloud, CloudKit, or iCloud Drive. No cloud capability or development team is required.
- Users get files through Export and Import.
- The 50-diagram limit applies to active diagrams (those without a `deletedAt`) and is enforced in the data layer, not just the UI. New, Duplicate, Import, and Restore all go through the same check.
- A launch task purges diagrams that were deleted more than 30 days ago.
- Cloud sync could be added later without changing the model, but it is out of scope for now.

### 5.4 Code structure
```
SereiaApp.swift                // App, WindowGroup, Settings, commands
Models/MermaidDiagram.swift
Services/DiagramStore.swift    // CRUD, 50-limit rule, import/export
Services/MermaidRenderer.swift // WKWebView bridge, export
Services/LiveLinkDecoder.swift // mermaid.live link import (pako)
Views/Gallery/…                // GalleryView, DiagramCard
Views/Canvas/…                 // CanvasView, FloatingZoomControls, StatusPill
Views/Editor/…                 // CodePanel, ConfigPanel, templates
Views/SettingsView.swift
Resources/mermaid/…            // mermaid.min.js, elk, katex, icons, render.html
```
Conventions: `@Observable` rather than Combine, async/await, Swift Testing for unit tests.

## 6. Non-Functional Requirements
- **Performance:** a typical diagram (under 200 nodes) renders in under 500 ms; typing stays smooth; ELK is used only when selected.
- **Privacy:** no analytics and no network requests. The network entitlement is on only because WebKit needs it to start (see section 5.1), and remote content is blocked.
- **Reliability:** autosave on every change and on quit; no data loss if rendering fails.
- **Security:** sandboxed, strict security level, no remote content, link confirmation.
- **App size:** bundling Mermaid, ELK, KaTeX, and icon packs adds tens of MB; keep the icon packs to a curated set.

## 7. Testing
- **Unit (Swift Testing):** the 50-limit rule (create, duplicate, import, and restore boundaries, and that Recently Deleted diagrams are not counted), frontmatter parsing, import/export parsing, mermaid.live link decoding, zoom clamping.
- **Render regression:** one sample diagram per supported type, rendered headlessly, checking for success. Run it whenever Mermaid is upgraded.
- **UI (XCUIAutomation):** create a diagram, edit it, confirm the preview updates; zoom buttons change the readout; deleting at 50/50 frees a slot.
- **Manual:** offline launch, relaunch with data intact, invalid syntax, Reduce Transparency, dark mode.

## 8. Milestones
See `progress.md` for the checklist.
1. **M1 Skeleton:** web view renders Mermaid offline.
2. **M2 Library and gallery:** model, CRUD, 50-limit, gallery UI.
3. **M3 Canvas:** zoom, pan, floating glass controls, per-diagram view state.
4. **M4 Editor and extended Mermaid:** code/config panel, live preview, frontmatter, themes, looks, ELK, icon packs, templates.
5. **M5 Export and sharing:** SVG/PNG/PDF, clipboard, drag-out, import, mermaid.live link import.
6. **M6 Polish:** version history, settings, multiple windows, accessibility, tests.

## 9. Out of Scope for v1
iCloud or any cloud sync, iCloud Drive files, App Store distribution, collaboration, AI diagram generation, plugin system, iOS/iPadOS (the design leaves that open), publishing links to a server, and editing the diagram by dragging nodes on the canvas.

## 10. Decisions
- "Extended Mermaid" means section 2.2 (beta diagram types, ELK, hand-drawn look, icon packs, frontmatter).
- Recently Deleted diagrams do not count toward the 50.
- Storage is local only: no iCloud, no iCloud Drive. Export and Import cover backup and moving files.
- macOS 26 is the minimum.
- Local use only: no App Store, no notarization.

## 11. Open Questions
None at the moment.
