# Sereia — Progress

Legend: `[ ]` to do, `[x]` done. See `spec.md` (v5) for details.

## Where we left off (end of session, 20 Nov 2026)
**Status.** M1, M2, M3, and M3.5 are built, checked, and pushed (last code commit `6c71fb4` on `main`, https://github.com/zakzc/Sereia, private). M4 (editor and extended Mermaid) is next and has not been started.

**To do in Xcode first** (my tools can't do these; each is a few clicks):
1. **App icon:** target `Sereia Project` > Build Settings > search `App Icon` > set **Asset Catalog App Icon Set Name** to `AppIcon`. The icon set is already in `Assets.xcassets` (source: `Design/AppIcon.svg`). Until this is set, the Dock icon is gray. Then rebuild and see how macOS 26 draws the transparent background (it may add its own plate); if it does, try an Icon Composer version with the background fill off.
2. **Make the tests runnable:** `SereiaTests` > General > Host Application > `Sereia` (it has no host, so linking fails), and add `SereiaTests` and `SereiaUITests` to the scheme (Product > Scheme > Edit Scheme > Test). Then run them: `SereiaTests.swift` (library), `CanvasTests.swift`, `HighlightTests.swift`. They were written and the same checks passed when run directly, but they have never run through the test target. If linking still fails, the app's `ENABLE_DEBUG_DYLIB` is the next suspect.
3. **Rename** the target and scheme from `Sereia Project` to `Sereia` (cosmetic).
4. **Untick Target Membership** for `spec.md`, `progress.md`, and `mermaid.png` (they are being copied into the app bundle). Delete `mermaid.png` (the 128 px original) if you don't need it.

**Look through the running app once** (I could not click through it myself): the gallery (new, open, edit, rename, duplicate, favorite, delete, restore, search, sort, list view, thumbnails); the canvas (background buttons, grid button, zoom controls, pinch, ⌘-scroll, drag, double-click, window resize, presentation mode with ⇧⌘F, reopening a diagram at its saved view); the highlight (hover, click, drag, Tab, Return, Esc, `Direct | Chain`, status pill). Also check whether the visual leak on another monitor still happens (I hardened the hidden thumbnail window and shrank the default window; I could not reproduce it).

**Then M4.** In order: code panel (inspector) with Code and Config tabs; code editor with line numbers, undo/redo, find/replace; debounced live preview and inline errors with a line number; click the status pill to jump to the error line; frontmatter and `%%{init}%%`; themes and a theme variable editor; looks (classic, handDrawn); ELK layout; KaTeX, markdown strings, icon packs; templates for every diagram type; render regression test. Highlighting for State diagrams comes after (it needs Mermaid's parsed data).

**Open questions** (also at the bottom of this file): Solarized Dark (assumed) or Light; should node fills and text follow the canvas palette (text on Dark and Solarized may be hard to read); adjust the proposed hex values after seeing them; is the 8% edge dimming right for 2.5 px lines; do the highlight colors read clearly on screen (Sepia's dark orange first).

**Known limits.** Mermaid takes about 0.8 to 1 s to draw 200 nodes (spec target is 500 ms); that is Mermaid's own layout time. The code panel is a temporary plain text editor until M4.

## M0: Project setup
- [x] Write `spec.md`
- [x] Write `progress.md`
- [x] Elaborate spec: extended Mermaid and UI design (v2)
- [x] Rename the app to "Sereia": `SereiaApp`, product name, display name (redone in the new project)
- [x] Move `spec.md` and `progress.md` to the project root so they aren't bundled into the app
- [ ] Rename the Xcode target and scheme from `Sereia Project` to `Sereia` (not possible with the available tools; do it in Xcode). The `.xcodeproj` is now `Sereia Project.xcodeproj`.
- [x] Set deployment target (macOS 26.0), macOS-only, bundle identifier `com.zakzangrando.Sereia`
- [x] App Sandbox enabled. Outgoing network connections are on because WebKit won't start without them (found in M1); remote content is blocked in the page instead.
- [x] Create folder structure (Models, Services, Views, Resources; empty until files are added)
- [x] Add a unit test target (Swift Testing) and a UI test target (`SereiaTests`, `SereiaUITests`)
- [ ] Add `SereiaTests` and `SereiaUITests` to the scheme's test plan (the scheme currently runs 0 tests)
- [x] Resolve open questions; update `spec.md` to v3 (local storage only, no iCloud, macOS 26, local use)

## M1: Skeleton
- [x] Bundle `mermaid.min.js` (pinned to 12.3.0, checksum verified against npm) and `render.html`, with the MIT license
- [x] `MermaidRenderer`: WKWebView bridge with `render(code, theme)`; syntax errors come back with a message and line number
- [x] Block network requests (content rule list, CSP, navigation policy); `securityLevel: strict`
- [x] Show a hardcoded diagram in a SwiftUI view, working offline (the temporary M1 `ContentView` was removed in M2; the diagram now shows in the temporary editor)
- [x] Report Mermaid version and supported diagram types from the bundle (version read from Mermaid's `info` diagram; types found by parsing one sample each; all 22 parse)
- [ ] Look at the window once to confirm the diagram is drawn (render reported success, but I could not take a screenshot)
- [ ] Untick Target Membership for `spec.md` and `progress.md` in Xcode (they are being copied into the app bundle)

## M2: Library and gallery
- [x] `MermaidDiagram` SwiftData model (local store only, no CloudKit)
- [x] `DiagramStore`: create, duplicate, rename, delete, favorite
- [x] Enforce the 50-diagram limit in the data layer (checked with 13 assertions run against an in-memory store)
- [x] Recently Deleted (kept 30 days, purged at launch; not counted toward the 50)
- [x] Restore needs a free slot (disabled at 50/50)
- [x] Recently Deleted view: Restore, Delete Permanently, Delete All
- [x] Gallery: card grid and list toggle, thumbnails (thumbnails are captured from the temporary editor after each render)
- [x] Sidebar: All, Favorites, Recently Deleted
- [x] Search (title and content) and sort (modified, created, name)
- [x] "n of 50" counter; disable New/Duplicate at 50 with a message
- [x] Card context menu; delete confirmation
- [x] Empty state with template picker (11 core templates, all checked to render)
- [x] Autosave (SwiftData saves on each change; `modifiedAt` updates on edit)
- [x] Temporary editor (code + preview) so a diagram can be opened and edited; replaced by M3/M4
- [ ] Unit tests for the 50-limit boundary: written in `SereiaTests.swift` but not run yet. The test target has no host app. In Xcode: `SereiaTests` > General > Host Application > `Sereia`; then run them
- [ ] Look through the gallery once in the running app (I launched it with no errors but could not click through it): new, open, edit, rename, duplicate, favorite, delete, restore, search, sort, list view, thumbnails

## M3: Canvas
Built in this milestone. Arrows were already drawn at 2.5 px (4 px for `==>`) before M3; the palette now sets their color.

**Canvas background and arrow colors** (spec section 3.3)
- [x] `CanvasBackground` with four palettes in one table: Dark `#1E1E1E` / light gray `#BDBDBD`, Light `#F5F5F5` / dark gray `#4A4A4A`, Solarized `#002B36` / green `#859900`, Sepia `#D8C3A0` / red `#9C2F2F`
- [x] Four background buttons at the top of the canvas (Liquid Glass group): swatch plus text label, a clear selected state, VoiceOver labels
- [x] Grid button next to the four background buttons (same glass group, after a divider): toggles the dotted grid, shows its on/off state, has a "Show Grid" / "Hide Grid" label for tooltip and VoiceOver
- [x] Store the grid choice per diagram (`showsGrid` on `MermaidDiagram`, on by default)
- [ ] Settings sets the default for new diagrams (moved to the M6 Settings window)
- [x] Replace the black/white arrow rule in `render.html` with the palette's arrow color (a CSS variable set from Swift); lines and arrowheads follow it. Class-diagram markers keep their own fill, so hollow (inheritance, aggregation) and filled (composition) still differ
- [x] Apply the background to the canvas, the grid dots, and the gallery thumbnails
- [x] Store the choice per diagram (`canvasBackground` on `MermaidDiagram`); a new diagram follows the system appearance (Light or Dark)
- [x] Keep every arrow color at 3 : 1 contrast or better with its background (measured: Dark 8.87, Light 8.13, Solarized 4.69, Sepia 4.28)
- [x] Checked on all four backgrounds with a flowchart, sequence, class, state, and entity-relationship diagram (rendered images viewed)

**Canvas and navigation**
- [x] Full-window canvas with a dotted grid (shown or hidden with the grid button above) and hidden toolbar background
- [x] Floating Liquid Glass zoom controls (−, %, +, Fit, 100%) using `GlassEffectContainer`
- [x] Zoom range 10%–1000%; View menu shortcuts (⌘+, ⌘−, ⌘0, ⌘9)
- [x] Pinch zoom, ⌘-scroll zoom
- [x] Drag and two-finger scroll panning with hand cursor. Space-drag isn't needed, because a plain drag already pans
- [x] Double-click (or two-finger double-tap) to fit
- [x] Save zoom and pan per diagram (saved 600 ms after the last change, and only once the user has changed the view; a diagram never moved opens fitted)
- [x] Floating status pill (render status, error line)
- [x] Status pill: click to jump to the error line (done in M4 step 1)
- [x] Full-screen presentation mode (⇧⌘F; Esc leaves)
- [x] Reduce Transparency (solid background instead of glass) and Reduce Motion (no zoom animation) fallbacks
- [x] Unit tests for zoom clamping, fit, the palettes, and contrast are written in `CanvasTests.swift`. They have not been run through the test target (see M2); the same checks passed when run directly
- [x] Unit tests for the grid default, the stored background, and the saved view (in `CanvasTests.swift`; same checks passed when run directly, including through a save, fetch, and duplicate)
- [x] Visual leak audit (an app background showing at the edge of another monitor): the only window the app creates itself is the hidden thumbnail window, so it is now fully transparent, click-through, can't take focus, and is hidden after every thumbnail. The default window size is 1000 × 680 so it fits a 1080-point portrait display. I could not reproduce the leak, so it still needs your confirmation
- [ ] Look through the canvas once in the running app (I could not click through it): background buttons, grid button, zoom controls, pinch, ⌘-scroll, drag, double-click, window resize, presentation mode, reopening a diagram at its saved view

Also changed in M3: thumbnails are now made by an off-screen web view (`ThumbnailService`), so they always show the whole diagram on its background and don't change your zoom.

## M3.5: Interactive highlighting
Spec section 3.5, built from the "Interactive repo dependency graph" spec (20 Nov 2026). It sits between M3 and M4 so later milestones keep their numbers.

Decided: Direct and Chain both ship (Direct is the default); Flowchart, Class, and Entity Relationship first, State later; each background gets its own blue and orange pair; status wording "N outgoing, M incoming"; Esc clears a pin first in presentation mode; the highlight logic keeps its tests.

Built and checked with real hit-testing, real events sent to the real classes, and rendered images. Not yet checked by clicking in the running app (see the last item).

1. **Read the graph**
- [x] `diagramGraph` in `render.html`: after each render, the page lists the nodes (`id`, label) and the edges (`id`, `from`, `to`)
- [x] Edge ends come from Mermaid's own parsed data (`getDiagramFromText`); the ids on the drawn elements only find the element for each node and edge. This handled ids with underscores and hyphens, a self-loop, and nodes inside a subgraph
- [x] Checked on Flowchart, Class, and Entity Relationship: node and edge counts match the code (for example 8 nodes and 9 edges in the test flowchart). State, Pie, and Sequence correctly return no graph
- [x] Empty or unsupported diagram: no highlighting, no hint, no error

2. **Pointer events reach the highlight**
- [x] Decision: the M3 interaction layer stays in front and asks the page which node is under the pointer (the first plan, passing mouse events to the page, would have moved panning into the page)
- [x] One question at a time, latest position only; a click asks again at the click point, so a fast move and click can't pin the wrong node
- [x] A click is a press and release under 4 points; a longer movement is a pan and never changes the highlight; hover is ignored while dragging
- [x] Panning, ⌘-scroll, pinch, double-click to fit (on empty space only), and the hand cursor work as in M3 (events sent to the layer: drag pans by the exact distance, a 3-point wobble is still a click)

3. **Pure logic in Swift** (`DiagramGraph`, `HighlightSelection`)
- [x] `selected` is `hovered` if set, otherwise `pinned`; nothing derived is stored
- [x] Connected set: Direct, and Chain with `reach`; cycles and self-loops are safe
- [x] Edge sets (blue outgoing, orange incoming) and the status text `<label>: N outgoing (blue), M incoming (orange)`; the idle hint
- [x] Unit tests in `HighlightTests.swift` (27 checks also run directly: all passed)

4. **Hover highlight**
- [x] Unconnected nodes dim to 25% and edges to 8%; highlighted edges are drawn last
- [x] Highlighted lines are 1.6 times thicker; blue outgoing, orange incoming
- [x] Three arrowhead sets (normal, blue, orange) by copying each marker; hollow markers stay hollow (class inheritance and aggregation, entity "zero" circle), filled ones take the highlight color
- [x] Status pill shows the highlight text, and the idle hint when nothing is selected; errors still win
- [x] Mouse leave resets; Reduce Motion means no fade, otherwise 120 ms

5. **Click to pin**
- [x] Click a node to pin and click again to unpin; click empty space to clear
- [x] Hover previews on top of a pin; pin symbol on the status pill
- [x] Esc clears a pin; in presentation mode the first Esc clears and the second leaves
- [x] Keyboard: Tab and Shift-Tab between nodes (with a focus ring), Return or Space to pin
- [x] VoiceOver: one element per node, read as for example "Start, 1 outgoing, 0 incoming"; focus highlights, press pins. (Checked by reading the elements; not heard with VoiceOver itself)

6. **Chain mode**
- [x] `Direct | Chain` control after a divider in the canvas buttons, shown only for diagrams that can be highlighted
- [x] Chain highlights everything reached and everything reaching, with the blue and orange edge rules from spec section 3.5

7. **Colors and checks**
- [x] Highlight colors per background, in the `CanvasBackground` table: Dark `#5AA9FF` / `#FF8A4C`, Light `#1A5FB4` / `#C2410C`, Solarized `#4FA3FF` / `#FF7A3D`, Sepia `#0B3F8A` / `#8A3A00` (blue / orange; measured 4.6 to 7.1 : 1)
- [x] Unit test: every highlight color keeps at least 3 : 1 against its background
- [x] Looked at images on all four backgrounds, in Direct and Chain, on Flowchart, Class, and Entity Relationship. Sepia's dark orange (it reads as brown) is distinct from the red arrows in the image, but it is still the one to check first on your screen
- [x] Thumbnails, exports, and copied images never include a highlight (the thumbnail renderer never gets one)
- [x] Timing on 200 nodes and 392 edges: a highlight change takes 6 to 14 ms (limit 50 ms), finding a node under the pointer under 1 ms. Reading the graph adds no measurable time
- [ ] Look through the highlight in the running app: hover, click, drag, Tab, Esc, Direct | Chain, the status pill, and presentation mode (I could not click through the app myself)
- [ ] Is 8% edge dimming right for 2.5 px lines? (Look on screen)

Found while measuring: Mermaid itself takes about 0.8 to 1 s to draw 200 nodes with 392 edges, over the 500 ms target in the spec. That is Mermaid's layout time and is not caused by highlighting. A typical diagram is far faster.

## M4: Editor and extended Mermaid
Split into seven steps, each shippable on its own. Do them in order.

### M4.1 Code editor (built 23 Nov 2026, checked in the running app)
- [x] Code panel on the left (your choice; `.inspector` can only sit on the right, so it is an `HSplitView`): resizable by dragging the divider (240 to 700 pt), hidden with ⌥⌘I or the toolbar button, hidden in presentation mode
- [x] Status pill: click an error that has a line to open the panel and select that line (`CodeEditorView`, `CodePanel`)
- [x] Code editor (`CodeEditorView`, an `NSTextView` with a line number ruler): line numbers, undo/redo, find/replace (⌘F), no smart quotes or dashes
- [x] Debounced live preview (~400 ms; was already in `DiagramDetailView`)
- [x] Inline error with line number below the editor; the last valid render stays on the canvas
- [x] Syntax highlighting (`MermaidSyntax` tokenizer in Models; colors applied in `CodeEditorView` as temporary attributes, so undo and the saved text are untouched): diagram type, line-start keywords, arrows, strings, `%%` comments, `%%{init}%%` directives, frontmatter and its keys. Checked on a sample through the tokenizer; not yet looked at on screen. Not covered yet: text inside node brackets, numbers, and diagram-specific words that don't start a line
- [x] Look at the editor in the running app: typing, line numbers while scrolling, an empty last line, ⌘F, undo, the pill jump, the panel resize

### M4.2 Layout toggle and frontmatter
- [ ] Layout toggle: code only / split / canvas only
- [ ] Config tab shell in the code panel (Code and Config tabs; the tabs below fill it)
- [ ] Frontmatter and `%%{init}%%` support (read, and write back without losing the user's text)
- [ ] Preserve `accTitle` / `accDescr`

### M4.3 Themes
- [ ] Themes (default, dark, forest, neutral, base) in the Config tab
- [ ] Theme variable editor (for `base`)
- [ ] Store the theme per diagram in the frontmatter

### M4.4 Looks and layout engines (built 24 Nov 2026; M4.2 and M4.3 skipped for now)
- [x] Looks: classic and handDrawn (Mermaid reads `look` from the frontmatter `config:` block)
- [x] Layout engines: dagre and ELK. `@mermaid-js/layout-elk` 1.0.2 is bundled as one script (`Resources/mermaid-layout-elk.iife.js`, 2.4 MB, with its MIT license), because the web view can't load ES modules from files. Built with esbuild from the npm package; registered in `render.html`
- [x] Stored per diagram in the frontmatter (`DiagramStyle` reads and writes `look` and `layout` in `config:`; classic and dagre, the defaults, are stored as no key). Without M4.2 there is no Config tab yet, so a **Style** menu in the toolbar sets them
- [x] Checked in a web view: the bundled page renders with `layout: elk` and `look: handDrawn` (the drawing changes size and has the hand-drawn paths); `DiagramStyle` checked on adding, replacing, and removing keys, existing frontmatter, and its own indentation
- [ ] Look at it in the running app: the Style menu (checkmarks follow the code, edits in the code update the menu), ELK on a large diagram, handDrawn on a few diagram types, highlighting still working with ELK and handDrawn, thumbnails
- Not done: the Config tab (M4.2). `layout`/`look` set with `%%{init}%%` are not read by the menu. The app is about 2.4 MB larger

### M4.5 Extended syntax
- [ ] KaTeX math
- [ ] Markdown strings
- [ ] Font Awesome icons
- [ ] Bundle a curated set of icon packs for Architecture diagrams (check the app size)

### M4.6 Diagram types and templates
- [ ] Support all diagram types (core + extended); decide on ZenUML
- [ ] Template menu and Samples gallery for every diagram type

### M4.7 Safety and regression
- [ ] Link handling: disable click callbacks, confirm before opening URLs
- [ ] Render regression test: one sample per diagram type

## M5: Export and sharing
- [ ] Export SVG, PNG (scale/DPI, transparent/solid, padding), PDF, using the diagram's canvas background and arrow color
- [ ] Export `.mmd` and Markdown (fenced `mermaid` block)
- [ ] Record the Mermaid version with each export
- [ ] Copy image (⌘⇧C), copy source, copy as Markdown
- [ ] Drag the rendered image out of the app
- [ ] Share sheet
- [ ] Import `.mmd` / `.mermaid` / `.md` (multiple blocks; respect the 50 limit, and tell the user if the import is refused or truncated)
- [ ] Import mermaid.live links (pako decode)
- [ ] Unit tests for import/export parsing and link decoding

## M6: Polish
- [x] App icon artwork: now the mermaid from `mermaid-2.ico` (25 Nov 2026), converted to the ten `AppIcon.appiconset` sizes. The 512 and 1024 px sizes are scaled up from the 256 px source, so they are a little soft; a 1024 px original would fix that. (The earlier vector, `Design/AppIcon.svg`, is in git history.)
- [ ] Select the icon in Xcode: target `Sereia Project` > Build Settings > All > filter `AppIcon` > **Asset Catalog App Icon Set Name** = `AppIcon` (my tools can't set `ASSETCATALOG_COMPILER_APPICON_NAME`). Until then Xcode builds have no icon. The copy in `/Applications` has one, because it was built with `xcodebuild ... ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon`
- [ ] Untick Target Membership for `mermaid-2.ico` (it is being copied into the app bundle)
- [x] Installed app: a Release build is copied to `/Applications/Sereia.app` (ad-hoc signed, local use). It does not update itself; rebuild with `xcodebuild -project "Sereia Project.xcodeproj" -scheme "Sereia Project" -configuration Release -derivedDataPath /tmp/sereia-release ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon build`, quit Sereia, and copy the result over it
- [x] Larger diagrams (25 Nov 2026): `render.html` sets Mermaid's `maxTextSize` to 500,000 characters (default 50,000) and `maxEdges` to 2,000 (default 500). A test graph of 550 nodes and 1,820 edges rendered in about 10 s. Raise `maxEdges` if a graph passes 2,000 edges
- [ ] Untick Target Membership for `mermaid.png` (it is being copied into the app bundle); delete it if you no longer need the 128 px original
- [ ] Check how macOS 26 draws the transparent icon in the Dock (it may add its own plate behind it)
- [ ] Version history (last 20 snapshots) — nice-to-have
- [ ] Settings window: General (default canvas background or follow system, grid on for new diagrams, auto-fit), Editor (font, line numbers, wrap, debounce), Rendering (look, layout engine, security level, icon packs), About (Mermaid version)
- [ ] Menus and shortcuts: ⌘N, ⌘D, ⌘E, ⌘F, ⌘⇧C, ⌘⌥I, ⌘⇧F
- [ ] Multiple windows
- [ ] Accessibility pass (VoiceOver, `accTitle`/`accDescr`, keyboard-only navigation, contrast, text size)
- [ ] Performance check: a diagram under 200 nodes renders in under 500 ms
- [ ] UI tests (create and edit, zoom readout, delete at 50/50 frees a slot)
- [ ] Manual checks: offline launch, data survives relaunch, invalid syntax, dark mode

## Optional / later
- [ ] Minimap
- [ ] Folders and tags
- [ ] ZenUML (decide in M4)
- [ ] Per-diagram `loose` security level, with a warning
- [ ] Highlighting for State diagrams (needs Mermaid's parsed data), then Mindmap, Block, and Sequence

## Decisions
- "Extended Mermaid" = spec section 2.2
- Recently Deleted does not count toward the 50
- Local storage only; no iCloud or iCloud Drive
- macOS 26 minimum
- Local use only (no App Store, no notarization)
- Four canvas backgrounds (Dark, Light, Solarized, Sepia) with arrows in light gray, dark gray, green, and red; stored per diagram
- A grid button next to the background buttons shows or hides the dotted grid (on by default, stored per diagram)
- Interactive highlighting (M3.5): hover previews, click pins; direct connections stay at full opacity and the rest dims; outgoing lines blue, incoming orange; state lives with the open diagram and is never saved
- Only the highlight behavior of the "Interactive repo dependency graph" spec is used. Its extractor, layout, `graph.json`, and viewer parts are not
- Highlight rules are pure Swift and tested; the page only reports events and applies styles
- Highlight is view-only: thumbnails and exports never include it
- Direct and Chain both ship, with Direct as the default; Flowchart, Class, and Entity Relationship first (State later)
- Each background gets its own blue and orange highlight pair, chosen for visibility; status wording is "N outgoing, M incoming"; Esc clears a pin before leaving presentation mode (may change after real use); the highlight tests are kept

## Open questions
All answered on 23 Nov 2026: Solarized Dark is kept; node fills and text stay as they are; the hex values are fine; 8% edge dimming is right for now; the highlight colors read clearly.
