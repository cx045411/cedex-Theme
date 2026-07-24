# Codex Dream Skin Design System

## 1. Atmosphere & Identity

Codex Dream Skin is a restrained desktop customization layer: artwork supplies the atmosphere while native Codex remains legible and operational. Its signature is adaptive material depth—readability washes, translucent surfaces, and a single controlled accent can change with a package without replacing Codex's information architecture.

## 2. Color

All renderer colors originate from the variables declared in `windows/assets/dream-skin.css`.

| Role | Token | Usage |
|---|---|---|
| Canvas | `--dream-canvas` | Window background and deepest layer |
| Surface | `--dream-surface` | Route background and readability wash |
| Raised surface | `--dream-surface-raised` | Cards, composer, controls |
| Sidebar | `--dream-sidebar` | Navigation layer |
| Text | `--dream-text` | Primary text |
| Muted text | `--dream-text-muted` | Secondary text |
| Accent | `--dream-accent` | Active controls, focus, selected state |
| Accent ink | `--dream-accent-ink` | Content placed on the accent |
| Line | `--dream-line` | Strong rim and focus separation |
| Soft line | `--dream-line-soft` | Quiet dividers |
| Theme glow | `--dream-theme-glow` | Optional package-selected luminous depth |

Light and dark ramps are computed from these tokens. Theme packages may provide one `#RRGGBB` accent; they may not inject arbitrary CSS.

## 3. Typography

| Role | Size | Weight | Line height | Tracking | Usage |
|---|---:|---:|---:|---:|---|
| Display | 28px | 650–720 | 1.20–1.25 | preset-controlled | Home artwork title |
| Heading | native Codex scale | 600–700 | native | preset-controlled | Page and section headings |
| Body | native Codex scale, minimum 14px | 400 | native | normal | Reading and controls |
| Caption | native Codex scale | 500–600 | native | normal | Metadata and status |

- UI font token: `--dream-font-ui`; the default is Segoe UI Variable with Chinese system fallbacks.
- Display font token: `--dream-font-display`; only headings and the artwork title use it.
- Package presets are finite and local-only: `system`, `editorial`, `cinematic`, `technical`.
- Tracking presets are `normal`, `relaxed`, and `wide`. Wide tracking applies to display text, not paragraphs or code.
- No remote font download is required; presets use Windows/system fallbacks.

## 4. Spacing & Layout

The base unit is 4px. Existing renderer spacing follows the 4px rhythm: 8, 12, 16, 20, 24, 28, 32, and 40px. The native Codex shell owns page layout and scroll behavior. Dream Skin may layer backgrounds and materials but must not relocate native navigation or change document reading order.

Responsive contracts:

- desktop: artwork may span the full shell when its aspect ratio is at least 1.75;
- compact desktop/tablet: home artwork and suggestions reduce height and padding;
- narrow viewport: the readability wash becomes centered and text remains single-column;
- pet sprites remain pointer-transparent and never intercept controls.

## 5. Components

### Adaptive artwork layer

- Structure: body or route pseudo-element plus native content above it.
- Variants: standard, wide; safe areas left, right, center, none; task ambient, banner, off.
- States: automatic image analysis or explicit package metadata.
- Accessibility: decorative only and never part of the accessibility tree.

### Readability surface

- Structure: native sidebar, suggestion card, composer, or utility bar with token overrides.
- Variants: `default`, `glass`, `crystal`.
- States: native hover, active, selected, focus, disabled, loading, empty, and error remain owned by Codex; the skin changes only material/color tokens.
- Accessibility: primary text retains the native size and visible contrast; focus styling is not removed.

### Theme typography

- Structure: root preset classes consumed by body and heading selectors.
- Variants: system, editorial, cinematic, technical; normal, relaxed, wide tracking.
- States: static; no font-loading state because presets use local fonts.
- Accessibility: body copy does not receive display tracking.

### Desktop pet

- Structure: one decorative `img` attached to `body`.
- Variants: bottom-left/right, small/medium/large, still/float.
- States: installed or absent; reduced-motion disables animation.
- Accessibility: empty alt text, `aria-hidden`, and pointer-events disabled.

## 6. Motion & Interaction

Micro transitions use 180ms with `cubic-bezier(.22, 1, .36, 1)`. Pet floating uses transform only and is disabled by `prefers-reduced-motion`. Theme effects must not animate layout, blur, width, height, or scroll position.

## 7. Depth & Surface

The strategy is mixed tonal shift plus luminous rim:

- `default`: native adaptive surfaces with quiet separation;
- `glass`: translucent tonal layers and moderate blur;
- `crystal`: a darker translucent body, soft inner rim, increased saturation, and no hard black shadow;
- glow `none`, `soft`, or `accent`: one controlled halo using `--dream-theme-glow`.

The Tiga direction uses `crystal` plus `accent`: deep cosmic violet canvas, silver-white text, cyan/violet highlights, and a restrained luminous edge inspired by the supplied effect reference. It does not copy the reference screen's invented navigation or features.

## 8. Accessibility Constraints & Accepted Debt

- Target: WCAG 2.2 AA where the host DOM permits; body text contrast floor 4.5:1 and large text 3:1.
- Theme packages cannot inject CSS, HTML, scripts, or remote fonts.
- Native keyboard order and semantic controls are preserved.
- Reduced motion is respected.
- Accepted debt: Codex desktop DOM uses versioned/hashed selectors; the renderer is covered by fixture tests and must be visually rechecked after significant Codex UI updates.
