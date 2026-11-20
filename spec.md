# Spec: Sereia — Mermaid Visualizer for macOS

Version 5 of the spec. Storage is local only (no iCloud), the app is for local use, and macOS 26 is the minimum. New in v4: four canvas background buttons (Dark, Light, Solarized, Sepia) with a matching arrow color for each (section 3.3). New in v5: interactive highlighting, where hovering or clicking a node highlights its connections (section 3.5), built from the "Interactive repo dependency graph" spec of 20 Nov 2026.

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
- **Trackpad and mouse:** pinch to zoom, ⌘-scroll to zoom, two-finger scroll or click-and-drag to pan. Hand cursor while dragging. A plain drag already pans, so no Space key is needed.
- Double-click to fit.
- A dotted grid background, like a Freeform board. The dots are tinted to suit the chosen background.
- **Grid button:** a button next to the four background buttons shows or hides the dotted grid (see below).
- Zoom and pan are remembered per diagram.

**Canvas background and arrow colors**
- **Four buttons at the top of the canvas** change the canvas background: **Dark**, **Light**, **Solarized**, and **Sepia** (dark beige). The selected one is clearly marked.
- Each background has its own **arrow color**, so arrows stay visible on every background. Arrows, lines, and arrowheads all use it. This replaces the earlier rule (black or white, following the system appearance), which let a light background come too close to white and hide the arrows.

| Button | Canvas background | Arrows and lines | Contrast (approx.) |
|---|---|---|---|
| Dark | `#1E1E1E` (dark gray) | `#BDBDBD` (light gray) | 8.9 : 1 |
| Light | `#F5F5F5` (soft white) | `#4A4A4A` (dark gray) | 8.1 : 1 |
| Solarized | `#002B36` (Solarized Dark base) | `#859900` (Solarized green) | 4.7 : 1 |
| Sepia | `#D8C3A0` (dark beige) | `#9C2F2F` (dark red) | 4.3 : 1 |

- Dark and Light use neutral grays instead of pure white and black. Solarized uses green arrows and Sepia uses red arrows.
- These values are a proposal, kept in a single palette table in code so they are easy to adjust. Every arrow color must keep at least a **3 : 1** contrast with its background.
- The choice is **remembered per diagram**. A new diagram starts as Light or Dark to match the Mac's appearance, and Settings can set a fixed default (section 4.4).
- The background and arrow color also apply to gallery thumbnails and to exports (section 3.4).
- The background is separate from the Mermaid theme (`default`, `dark`, `forest`, and so on, section 2.2). The theme controls node colors, and the canvas palette controls the background and the arrows.
- The existing thicker arrows stay: 2.5 px for normal lines, 4 px for heavy (`==>`) lines.

**Grid button**
- One button, placed right next to the four background buttons and separated from them by a thin divider, toggles the dotted grid on and off. It is a toggle, not a fifth background.
- It shows its state (on or off) clearly, has the text label "Show Grid" or "Hide Grid" for tooltips and VoiceOver, and uses an SF Symbol such as `circle.grid.3x3`.
- The grid is **on by default**. The choice is **remembered per diagram**, and Settings can set the default for new diagrams (section 4.4).
- Hiding the grid leaves just the flat background color. Gallery thumbnails and exports follow the same setting.
- Optional minimap (later).

### 3.4 Export and sharing
- **SVG**, **PNG** (1x/2x/3x or custom DPI, transparent or solid background, padding), and **PDF**.
- Export the diagram source as `.mmd` and as a Markdown file with a fenced `mermaid` block.
- Copy image (⌘⇧C), copy source, and copy as Markdown.
- Exports use the selected canvas background and its arrow color. A transparent PNG keeps the arrow color too, so pick a palette that suits where the image will be used.
- Drag the rendered image out of the app.
- Share sheet.
- Import `.mmd`, `.mermaid`, and `.md` (all Mermaid blocks in the file can be imported as separate diagrams, limit permitting).
- Shareable links in the mermaid.live format are **import-only** in v1: pasting a `mermaid.live/edit#pako:...` link creates a diagram from it. This needs a pako (zlib) decoder, and is a convenience, not a core feature.

### 3.5 Interactive highlighting
Hover or click a node and its connections light up, so you can follow a path through a busy diagram. This comes from the "Interactive repo dependency graph" spec (20 Nov 2026, @Zak). Its highlight behavior and rules are adopted as written. Its extractor, layout, `graph.json`, and drawing parts are not, because Mermaid already reads and lays out the diagram (see "What is adopted" below).

**What the user sees**
- Hover or click a node: that node and everything directly connected to it stay at full opacity. Everything else drops to about **25%** (nodes and their labels) or **8%** (edges).
- Lines from the selected node to the nodes it points to turn **blue** and thicker. Lines from the nodes that point to it turn **orange** and thicker. The arrowheads follow.
- The status pill (section 4.3) reads `<label>: N outgoing (blue), M incoming (orange)`. With nothing selected, it reads `Hover or click a node to explore`. An error still takes priority over this text.
- Mouse leave resets everything. The wording "imports / imported by" in the source spec fits a dependency graph, so Sereia uses "outgoing / incoming" instead (confirmed).

**Selection state.** Two values, both empty when the diagram opens. Everything else is derived on every redraw and never stored.

| State | Set by |
|---|---|
| `hovered` | the pointer enters a node (cleared on leave), or keyboard focus on a node (cleared on blur) |
| `pinned` | click on a node (click it again to unpin); click on empty space clears it; Enter or Space on a focused node toggles it; Esc clears it |

`selected` is `hovered` if set, otherwise `pinned`. Hover previews and click pins, so you can move the pointer to read labels without losing the highlight.

- A click is a press and release that moves less than about 4 points. Anything longer is a pan (section 3.3), so panning never changes the highlight. Hover is ignored while dragging.
- Selection state lives with the open diagram. It is not saved, not in SwiftData, and not application-wide.
- In presentation mode, Esc first clears a pinned node. A second Esc leaves presentation mode. (Confirmed for now, and it may change after real use.)

**Highlight rules**

| Item | Condition | Appearance |
|---|---|---|
| Node | nothing selected, or it is the selected node, or it is directly connected to it | opacity 1 |
| Node | anything else | opacity 0.25 |
| Edge | nothing selected | normal: palette arrow color, normal width, opacity 1 |
| Edge | `from` is the selected node | blue, thicker, opacity 1 |
| Edge | `to` is the selected node | orange, thicker, opacity 1 |
| Edge | any other | normal color and width, opacity 0.08 |

- Draw order: dimmed edges first, then highlighted edges on top, then nodes.
- Highlighted edges are 1.6 times their normal width. Heavy `==>` lines stay heavier than normal lines.
- Arrowheads: one set per edge state (normal, blue, orange). A marker can't take its color from the line that uses it in every renderer, so each state gets its own marker.
- Reduce Motion: the opacity changes at once. Otherwise they fade over about 120 ms.
- Edge direction is the declared source to target. An undirected (`---`) or two-way line still counts as source to target. A self-loop counts once as outgoing and once as incoming.

**Direct and Chain**
- **Direct** (first version): only the nodes directly connected to the selected node, as above.
- **Chain**: everything the node reaches, and everything that reaches it, through any number of connections. The same rules apply, with the connected set and the blue and orange edges widened as below. A visited set makes cycles safe.

```
function reach(start, next):          # next = outgoing or incoming lists
    seen  = empty set
    stack = [start]
    while stack is not empty:
        for id in next[stack.pop()] or []:
            if id not in seen:
                seen.add(id)
                stack.push(id)
    return seen

down = reach(selected, outgoing)
up   = reach(selected, incoming)
connected = {selected} + down + up
blue edge:   from is in ({selected} + down) and to is in down
orange edge: to is in ({selected} + up) and from is in up
```

- Both ship in the first build, behind a `Direct | Chain` control in the canvas buttons (section 4.3). Direct is the default, because "paths" asks for Chain only when you choose it. The selected mode is a view setting, not saved with the diagram.

**Which diagrams.** The first version covers **Flowchart, Class, and Entity Relationship**. **State** comes later: its edges don't name their ends in their ids, so it needs Mermaid's parsed data. Other types (Mindmap, Block, Sequence, and so on) are not highlighted yet (see Out of Scope).

**Colors.** Each background has its own blue (outgoing) and orange (incoming) pair, chosen for visibility and clarity of the connections, so the lines stand out from the normal arrows on every background. Each color must keep at least a 3 : 1 contrast with its background. These pairs aim higher, at 4.5 : 1 or more (measured):

| Background | Normal arrows | Blue (outgoing) | Orange (incoming) |
|---|---|---|---|
| Dark `#1E1E1E` | `#BDBDBD` | `#5AA9FF` (6.8 : 1) | `#FF8A4C` (7.1 : 1) |
| Light `#F5F5F5` | `#4A4A4A` | `#1A5FB4` (5.8 : 1) | `#C2410C` (4.8 : 1) |
| Solarized `#002B36` | `#859900` | `#4FA3FF` (5.7 : 1) | `#FF7A3D` (5.8 : 1) |
| Sepia `#D8C3A0` | `#9C2F2F` | `#0B3F8A` (5.9 : 1) | `#8A3A00` (4.6 : 1) |

- The source spec's single pair, `#378ADD` and `#D85A30`, passes on Dark, Light, and Solarized but fails on Sepia (2.1 and 2.3 : 1), so it is not used.
- Sepia is the hardest case. Its normal arrows are red, and a dark orange is close to red, so the Sepia orange is the one to check on screen first. The highlighted lines are also thicker, and blue against orange differs by hue, so the two directions don't rely on one cue alone.
- The pairs live in the same palette table as the background and arrow colors (section 3.3), so they are easy to adjust.

**Highlight is view-only.** Gallery thumbnails, exports, and copied images always show the normal diagram, never a highlight.

**Where the graph comes from.** The page reads the rendered diagram after each render and builds a list of nodes (`id`, label) and a list of edges (`id`, `from`, `to`). Findings from probing Mermaid 12.3.0 output:

| Diagram | How an edge names its ends |
|---|---|
| Flowchart | edge `data-id="L_A_B_0"` (from, to, index); node id ends `flowchart-A-0` |
| Class | edge `data-id="id_Animal_Dog_1"`; node id ends `classId-Animal-0` |
| Entity relationship | edge `data-id="id_entity-CUSTOMER-0_entity-ORDER-1_0"` |
| State | edge `data-id="edge0"`: no endpoints in the id |
| Sequence | messages have `data-from` and `data-to`, but there are no `g.node` elements |
| Mindmap | edge `data-id="edge_0_1"` (node indexes) |
| Block | edge `data-id` ends `…-a-b` |
| Architecture | no edge elements found with the usual selectors |

Ids can contain underscores, so reading the ends from the id alone is fragile. Where Mermaid's own parsed data is available (for example the flowchart edge list), use that, and use the ids only as a fallback. The first build step checks each type by eye.

**What is adopted from the source spec**

| Source spec | In Sereia |
|---|---|
| Highlight behavior, state (`hovered`, `pinned`, `selected`), and highlight rules | Adopted (above) |
| Three arrowheads, one per edge state | Adopted |
| Direct first, Chain later | Adapted: Direct and Chain ship together, with Direct as the default |
| Derived data is computed, never stored; selection state is not global; no new library | Adopted |
| No nested conditional expressions | Adopted as a code style rule (section 5.4) |
| Extractor, `graph.json`, layout, node drawing, legend, and group colors | **Not adopted.** Mermaid already reads and lays out the diagram, so there is no extractor or file, and nodes keep Mermaid's own look |
| "Do not write tests" | **Not adopted.** It conflicts with Sereia's test rule (section 7). The selection logic is pure, so it is tested (confirmed) |
| "Do not edit existing source files" | Not applicable. This feature changes the canvas, the page, and the interaction layer |
| Pitfalls about barrels, aliases, and path separators | Not applicable. Large diagrams, an empty diagram, and repeated labels are covered in section 6 and below |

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
- **Background buttons** (top center of the canvas): a Liquid Glass group of four buttons, Dark, Light, Solarized, and Sepia. Each shows a small swatch of its background with its arrow color, plus a text label, and the selected one has a visible ring. They belong to the same `GlassEffectContainer` family as the zoom controls.
- **Grid button:** in the same group, after a divider, a toggle that shows or hides the dotted grid.
- **Highlight mode:** a `Direct | Chain` control in the same group, after another divider. It is shown only for diagrams that can be highlighted.
- **Status pill during highlighting:** while a node is hovered or pinned, the pill shows the highlight text (section 3.5). A pinned node adds a small pin symbol, so you can tell it from a hover. When nothing is selected and the diagram can be highlighted, it shows the idle hint.
- **Code panel:** an inspector or side panel (left or right, user's choice) with two tabs, *Code* and *Config* (frontmatter, theme, look, layout engine), as in mermaid.live. It can be resized and hidden with ⌘⌥I or a toolbar button.
- **Floating zoom controls:** a Liquid Glass capsule at the bottom right with −, percentage, +, Fit, and 100%. Built with `GlassEffectContainer` and `glassEffect`. They fade when idle, if that feels right in testing.
- **Floating status pill** (bottom left): render status ("Rendered", "Error on line 4"), with a click to jump to the error.
- **Toolbar:** back to Gallery, title (editable, with a title menu for Rename, Duplicate, Move), a Layout menu (code only, split, canvas only), Template menu, Export, Share.
- **Full-screen presentation mode:** hides all chrome. Esc exits.

### 4.4 Settings
- General: default canvas background (Dark, Light, Solarized, Sepia, or follow the system appearance), whether the grid is on for new diagrams, auto-fit on open.
- Editor: font and size, line numbers, wrap lines, debounce delay.
- Rendering: default look, layout engine, security level, icon packs.
- About: Mermaid version.

### 4.5 Menus and shortcuts
Standard File/Edit/View/Window/Help menus. Key shortcuts: ⌘N new, ⌘D duplicate, ⌘E export, ⌘F find in code, ⌘+/−/0/9 zoom, ⌘⇧C copy image, ⌘⌥I toggle code panel, ⌘⇧F full screen.

### 4.6 Accessibility
VoiceOver labels on all controls and a text description of the diagram from `accTitle`/`accDescr`; keyboard-only navigation of the gallery and canvas controls; sufficient contrast in both appearances; Reduce Transparency and Reduce Motion respected (glass falls back to solid materials). Highlighting works without a pointer: Tab moves between nodes (which highlights them), Enter or Space pins, and Esc clears. Each node reads out as, for example, "Start, 2 outgoing, 1 incoming". The four background buttons and the grid button have text labels for VoiceOver and a selected or on/off state that does not rely on color alone, and arrows keep at least a 3 : 1 contrast with every background.

## 5. Architecture

### 5.1 Rendering
- `WKWebView` wrapped in an `NSViewRepresentable`, loading a local HTML shell with the bundled `mermaid.min.js`, ELK layout package, KaTeX, and icon packs.
- The page exposes `render(code, config)`. Swift calls it with `callAsyncJavaScript` and gets back SVG or an error with a line number.
- The web view blocks all network requests and has JavaScript from diagram content disabled via Mermaid's security level. Blocking has three layers: a content rule list (http, https, ws, wss, ftp), a Content Security Policy in the page, and a navigation policy that only allows local files. A self-check (`isNetworkBlocked`) confirms a remote request fails.
- **Sandbox note:** WebKit's web content process does not start in a sandboxed app without the outgoing network connections entitlement (`com.apple.security.network.client`), so the app has it enabled. The app itself makes no network requests; the layers above keep the page offline.
- Pan and zoom are applied in the web layer and driven by an `@Observable` state object in Swift. The canvas grid is drawn natively behind a transparent web view.
- Gallery thumbnails are made by a separate off-screen web view that draws the whole diagram, fitted, on its canvas background. The user's zoom and pan are never touched.
- **Highlighting (section 3.5):** Swift owns the selection state and the highlight rules, as pure functions, so they can be tested. The page only does three things: it reads the nodes and edges after each render, it says which node is under a point, and it applies the styles Swift sends back (a class on each node and edge, plus the three arrowhead sets). A highlight change is one call into the page.
- **Pointer events (as built):** the interaction layer from M3 stays in front and keeps handling every mouse, trackpad, and key event, so panning, double-click to fit, and the hand cursor work exactly as in M3. For hover it asks the page which node is under the pointer. Only one question is asked at a time and only the latest position is kept, so fast mouse moves never queue up. A click asks again at the click point instead of trusting the last hover, so a fast move followed by a click can't pin the wrong node. A double-click fits the diagram only on empty space. This replaced the first plan of passing mouse events through to the page, which would have moved panning into the page.
- **VoiceOver (as built):** the interaction layer exposes one accessibility element per node, labelled for example "Start, 1 outgoing, 0 incoming", with a position the page reports 250 ms after each redraw, zoom, or pan. VoiceOver can focus a node (which highlights it) and press it (which pins it).
- The arrow color comes from the chosen canvas palette. Swift passes it to the page (as a CSS variable), replacing the current black-or-white rule that follows the system appearance.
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
  canvasBackground: String     // dark | light | solarized | sepia (a new diagram follows the system appearance)
  showsGrid: Bool              // dotted grid on or off (on by default)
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
Models/CanvasBackground.swift  // the four palettes: background, arrow color, highlight colors, contrast check
Models/DiagramGraph.swift      // nodes and edges read from the rendered diagram; connected sets (Direct and Chain)
Models/HighlightSelection.swift // hovered, pinned, selected; styles and status text derived from them
Services/DiagramStore.swift    // CRUD, 50-limit rule, import/export
Services/MermaidRenderer.swift // WKWebView bridge, export
Services/ThumbnailService.swift // off-screen web view for gallery thumbnails
Services/LiveLinkDecoder.swift // mermaid.live link import (pako)
Views/Gallery/…                // GalleryView, DiagramCard
Views/Canvas/…                 // CanvasView, FloatingZoomControls, BackgroundPicker, StatusPill
Views/Editor/…                 // CodePanel, ConfigPanel, templates
Views/SettingsView.swift
Resources/mermaid/…            // mermaid.min.js, elk, katex, icons, render.html
```
Conventions: `@Observable` rather than Combine, async/await, Swift Testing for unit tests, no nested conditional expressions (nested ternaries), and no stored copies of derived data (compute it).

## 6. Non-Functional Requirements
- **Performance:** a typical diagram (under 200 nodes) renders in under 500 ms; typing stays smooth; ELK is used only when selected. A highlight change (hover in or out) updates in under 50 ms on a 200-node diagram, and doesn't slow panning or zooming.
- **Privacy:** no analytics and no network requests. The network entitlement is on only because WebKit needs it to start (see section 5.1), and remote content is blocked.
- **Reliability:** autosave on every change and on quit; no data loss if rendering fails.
- **Security:** sandboxed, strict security level, no remote content, link confirmation.
- **App size:** bundling Mermaid, ELK, KaTeX, and icon packs adds tens of MB; keep the icon packs to a curated set.

## 7. Testing
- **Unit (Swift Testing):** the 50-limit rule (create, duplicate, import, and restore boundaries, and that Recently Deleted diagrams are not counted), frontmatter parsing, import/export parsing, mermaid.live link decoding, zoom clamping, and the canvas palettes (each button maps to the right background and arrow color, every arrow color has at least a 3 : 1 contrast with its background, and a new diagram follows the system appearance), and the grid toggle (on by default, remembered per diagram).
- **Unit, highlighting:** the connected set for Direct and for Chain (including a cycle and a self-loop), `selected` is `hovered` before `pinned`, click toggles the pin and a click on empty space clears it, the node and edge styles (opacity 1, 0.25, 0.08; blue for outgoing, orange for incoming), and the status text, including the idle hint.
- **Render regression:** one sample diagram per supported type, rendered headlessly, checking for success. Run it whenever Mermaid is upgraded.
- **UI (XCUIAutomation):** create a diagram, edit it, confirm the preview updates; zoom buttons change the readout; deleting at 50/50 frees a slot.
- **Manual:** offline launch, relaunch with data intact, invalid syntax, Reduce Transparency, dark mode, and hover, click, drag, and keyboard highlighting on each supported diagram type and on all four backgrounds.

## 8. Milestones
See `progress.md` for the checklist.
1. **M1 Skeleton:** web view renders Mermaid offline.
2. **M2 Library and gallery:** model, CRUD, 50-limit, gallery UI.
3. **M3 Canvas:** zoom, pan, floating glass controls, per-diagram view state, four background buttons (Dark, Light, Solarized, Sepia) with a matching arrow color for each, and a grid show/hide button.
   - **M3.5 Interactive highlighting** (between M3 and M4, so later milestones keep their numbers): hover or click a node to highlight its connections (section 3.5).
4. **M4 Editor and extended Mermaid:** code/config panel, live preview, frontmatter, themes, looks, ELK, icon packs, templates.
5. **M5 Export and sharing:** SVG/PNG/PDF, clipboard, drag-out, import, mermaid.live link import.
6. **M6 Polish:** version history, settings, multiple windows, accessibility, tests.

## 9. Out of Scope for v1
iCloud or any cloud sync, iCloud Drive files, App Store distribution, collaboration, AI diagram generation, plugin system, iOS/iPadOS (the design leaves that open), publishing links to a server, and editing the diagram by dragging nodes on the canvas. For highlighting (section 3.5): diagram types other than Flowchart, Class, and Entity Relationship in the first version (State comes next), selecting a subgraph box, a hide list for very common nodes, and exporting an image with a highlight in it.

## 10. Decisions
- "Extended Mermaid" means section 2.2 (beta diagram types, ELK, hand-drawn look, icon packs, frontmatter).
- Recently Deleted diagrams do not count toward the 50.
- Storage is local only: no iCloud, no iCloud Drive. Export and Import cover backup and moving files.
- macOS 26 is the minimum.
- Local use only: no App Store, no notarization.
- The canvas has four backgrounds (Dark, Light, Solarized, Sepia), each with its own arrow color: light gray, dark gray, green, and red. Dark and Light use neutral grays rather than pure white or black.
- The background choice is stored per diagram.
- A grid button next to the background buttons shows or hides the dotted grid. It is on by default and stored per diagram.
- Hovering a node previews a highlight and clicking pins it. The node and its connections stay at full opacity and the rest dims. Outgoing lines are blue and incoming lines are orange. Selection state lives with the open diagram and is never saved.
- Direct and Chain ship together, with a `Direct | Chain` control. Direct is the default.
- The first version highlights Flowchart, Class, and Entity Relationship diagrams. State comes later.
- Each background has its own blue and orange highlight pair, chosen for visibility and clarity (section 3.5).
- The status text reads "N outgoing (blue), M incoming (orange)".
- In presentation mode Esc first clears a pin, then leaves presentation. This may change after real use.
- The highlight logic keeps its unit tests, even though the source spec says not to write tests.
- The highlight logic (selection rules, connected sets, styles, status text) is pure and tested. The page only reports pointer and keyboard events and applies the styles.
- Highlight is view-only: thumbnails and exports never include it.
- The "Interactive repo dependency graph" spec is adopted for its highlight behavior only. Its extractor, layout, `graph.json`, and viewer parts are not used (section 3.5).

## 11. Open Questions
- **Solarized variant:** the spec assumes **Solarized Dark** (`#002B36`). Do you want Solarized Light (`#FDF6E3`) instead? The green arrows would stay.
- **Node and text colors:** only the background and the arrows follow the palette for now. On Dark and Solarized, text that Mermaid draws directly on the canvas (for example sequence-diagram labels and edge labels) may be hard to read. Should node fills and text follow the palette too?
- **Exact colors:** the hex values in section 3.3 are proposals. Adjust them after seeing them on screen.
- **Dimmed edges at 8%:** the source value was chosen for thin 1-unit lines. Sereia's lines are 2.5 px, so 8% may still look too visible or too faint. Verify on screen and adjust.
- **Highlight colors on screen:** the per-background blue and orange pairs (section 3.5) are measured, not yet seen. Check Sepia's dark orange first, since its normal arrows are red.
