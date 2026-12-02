# Material UI component audit

The reference is [MUI v9.6.0](https://github.com/mui/material-ui/releases/tag/v9.6.0), commit [595a6eb64f2c629d0bfaaad43aca86862e963d7c](https://github.com/mui/material-ui/tree/595a6eb64f2c629d0bfaaad43aca86862e963d7c). The release was cloned directly from the official repository. The audit used `packages/mui-material/src`, `packages/mui-system/src`, and `docs/data/material` from that checkout. Fancy.ai uses QML and Qt Quick Controls for rendering, input and accessibility.

## Theme checklist

| MUI source | Fancy.ai implementation |
| --- | --- |
| `mui-system/createTheme/createSpacing` | `Mui.spacing()` uses an 8-unit base. Half steps and component padding use the same tokens where appropriate. |
| `mui-system/createBreakpoints` | Shared 0, 600, 900, 1200 and 1536 logical-pixel thresholds. Primary page reflow uses shared breakpoints. Content-driven constraints remain for compound controls. |
| `styles/createTypography` | Bundled Cascadia Mono (an app typeface choice) with shared sizes, weights, line heights and tracking. Display, headline and title map to h4, h5 and h6. |
| `styles/createPalette` | MUI action state opacity against the Fancy.ai charcoal, lavender and semantic palettes. Existing light mode and appearance settings remain available. |
| `styles/getOverlayAlpha`, `Paper` | Dark overlays use the MUI elevation alpha formula at menu and dialog elevations. Resting cards use the existing tonal palette. |
| `styles/createTransitions` and `styles/zIndex` | Shared easing and duration values for overlay entrances/exits, with app-level reduced motion and damped springs on selected geometry. Qt manages native popup stacking and focus. |

## Component checklist

| Native QML | Upstream counterpart | Applied or adapted |
| --- | --- | --- |
| `ExpressiveButton`, `PixelPill` | [Button, ButtonBase and IconButton](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Button) | Shared contained, outlined, text and custom tonal variants with medium sizing, focus, press and disabled states. Toolbar pills retain the app shape. |
| `ExpressiveSegments`, `FloatingPixelNav` | [ToggleButtonGroup, Tabs and BottomNavigation](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Tabs) | Selected and disabled states. The floating island and spring selection indicator are app extensions. |
| `ExpressiveText`, `ExpressiveHeading`, `MotionMetric`, `ExpressiveIcon`, `Icon` | [Typography and SvgIcon](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Typography) | Shared roles and 24-unit icon baseline. App illustrations remain native, and shared icons use SVG paths rendered by Qt. |
| `ExpressiveSurface`, `Surface`, `ExpressiveStat`, `ExpressiveEmpty` | [Paper, Card and Typography](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Paper) | Shared tonal surface roles, statistic and empty-state compositions. |
| `ExpressiveField`, `ExpressiveEditor` | [TextField, OutlinedInput and TextareaAutosize](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/OutlinedInput) | Dense and standard input heights, focus outline, error and disabled examples. Existing placeholder labels and clipboard handling are preserved. |
| `SurfaceSelect`, `ExpressivePicker` | [Select and Autocomplete](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Select) | Native selection and searchable single or multiple lists, with focus and window-bounded anchoring. |
| `ExpressiveCheck`, `ExpressiveChoiceIndicator`, `ExpressiveRadio`, `ExpressiveSwitch`, `ExpressiveSlider` | [Checkbox, Radio, Switch and Slider](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Switch) | Shared dimensions and checked feedback. Question choices keep semantic correct and incorrect colors. |
| `ExpressiveDialog`, `ExpressiveActions`, `ExpressivePopover`, `OverlayPlacement`, `OverlayMotion` | [Dialog, Modal, Popover and Grow](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Popover) | Native modal and anchored surfaces, bounded placement, focus restoration, outside click where applicable and Escape. |
| `SurfaceMenu`, `SurfaceMenuItem`, `SurfaceTooltip` | [Menu, MenuList, MenuItem and Tooltip](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Menu) | Default and dense rows, arrow and Home/End movement in menus, tooltip padding/entry delay. |
| `ExpressiveChip`, `ExpressiveSkeleton` | [Chip and Skeleton](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Chip) | Default chip height, pill geometry, and an accessible-independent placeholder in AI Studio while waiting for the first response. |
| `ExpressiveProgress`, `ExpressiveRing`, `ScoreTrend`, `SetsChart` | [LinearProgress and CircularProgress](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/LinearProgress) | Linear thickness and indeterminate state. Score rings and data charts remain native, domain-specific visualizations. |
| `MainShell`, `PixelHeader` | [AppBar and Snackbar](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/AppBar) | Shared toolbar and notification strata, retaining the existing app shell. |
| `OverlayPlacement`, `MotionCue`, `MotionReflow`, `MotionSpring` | [Grow and transitions](https://github.com/mui/material-ui/tree/v9.6.0/packages/mui-material/src/Grow) | Native geometry adapters and motion extensions. |
| `ExpressiveBackdrop`, `PixelScene`, `Appearance`, `ClockTools` | App services and artwork | Existing theme, wallpaper, timer, and stopwatch behavior. These have no direct MUI controls. |

## Expressive shape extension

[MUI theme shape customization](https://github.com/mui/material-ui/blob/v9.6.0/docs/data/material/customization/shape/shape.md) is the reference for overriding the default shape. Fancy.ai keeps the audited MUI behavior and layout, and assigns radii in the native `AppShape` singleton.

| Tier | Radius | Typical surfaces |
| --- | --- | --- |
| Extra small | 4 | Checkbox outlines, skeletons and compact markers |
| Small | 8 | Joined edges and small interaction accents |
| Medium | 12 | Menu state layers, tooltips and pressed actions |
| Large | 16 | Inputs, editors and nested panels |
| Extra large | 24 | Popovers, menus and emphasized inner surfaces |
| Container | 28 | Cards and modal dialogs |
| Expressive | 32 | Large workspace surfaces |
| Full | Half the shorter dimension | Standard buttons, chips, notifications, progress tracks and navigation |

Press, field focus and selector open states spring between shape roles without changing component layout. The protected menu highlight inset applies to paint only. The menu row still uses MUI's padding and hit area. Organic wallpaper shapes and illustrations keep their proportional outlines.

## Screen review and deviations

- Dashboard, Sets, wizard, Question Bank, Simulator, Results and Analytics share the theme and controls above. Study grids, charts, list rows and exam controls keep domain-specific sizing where text or scoring information requires it.
- AI Studio, Review, Answer History, Flashcards, Appearance, Clocks, Import, Backup, Reset and Storage use the same dialog, input and action primitives. File and folder pickers use the desktop Qt platform dialogs.
- The custom charcoal and lavender palette, card radii, title-case actions, tonal button variant, expressive progress rings, dock and background are extensions to the MUI defaults. Wide and compact compositions still have local minimum dimensions when required by question text, test controls or chart labels.
- This is a native MUI port. Browser-specific ripple, CSS shadow triples, floating-label notches and ARIA implementation details are not direct ports. Qt supplies keyboard and accessibility semantics, and focus rings and tonal elevations provide the visible feedback.
- The gallery is a standalone native view. Launch it with `./build/fancy.ai --component-gallery`. Tab, arrow, Enter and Escape exercise keyboard interactions. Flip its theme switch to inspect both palettes.

## Alignment

The MUI Button and Chip content-row patterns set the shared centerline. Button icon and label groups center within the padded content slot. Leading-action rows can opt into left alignment. Inputs reserve the OutlinedInput inset and InputAdornment gap before their icon. ComboBox chevrons use the common icon viewport. The shared Icon uses MUI SvgIcon’s 24-unit viewport and Fancy.ai’s 16, 20, 24, 32 and 40 logical-pixel sizes. Existing outlines were converted to vector paths. The renderer centers the measured paint bounds, including strokes, inside its allocated slot. Navigation keeps the same icon and label slots during the selection spring. Qt rounding can differ by a physical pixel at fractional scale.

## Icon alignment diagnostics

Use `./build/fancy.ai --alignment-debug` or add the flag to `--component-gallery`. Magenta marks component bounds, cyan marks icon viewports and centerlines, green marks measured glyph bounds, gold marks text baselines, and violet marks padding insets. The overlays are off by default. Press and navigation motion remain on surfaces and selection indicators, so glyph slots stay stationary.

## Verification

CTest includes normal startup, component gallery startup and study logic. UI verification uses isolated demo data. It covers navigation, the four Create Set steps, Simulator and Results, representative import, AI, appearance, clocks, backup, review and diagnostics overlays, and nested dropdown selection during reopen and resize. It does not certify every combination of control state, native desktop platform, or hardware refresh rate.

## Context-specific icon alignment

`IconContext` defines Fancy.ai's expressive sizes. The shared `Icon` uses the 24-unit SVG viewport convention from MUI SvgIcon and centers each glyph using its normalized ink bounds. MUI Button, ListItemIcon, CardHeader and BottomNavigationAction inform the slot structure and spacing.

| Context | Glyph | Alignment target |
| --- | --- | --- |
| Statistic | 40 px in a 64 px plate | Full value and description group, separated by 12 px |
| Set and template card | 28 px in a 48 px plate | Card content |
| Heading | 24 px in a 32 px plate | Title line or multiline title block |
| Action | 20 px | Label or standalone control |
| Toolbar | 24 px in a 40 px control | Label or standalone control |
| Menu | 24 px | Primary label |
| Input adornment | 20 px | Field or selected value |
| Navigation | 24 px | Navigation slot |
| Status | 16 px | Status slot or label |

Launch with `--alignment-debug` to display the glyph bounds, text baselines and labeled target lines. A green target line means the glyph midpoint matches the context target within the logical rounding tolerance. An orange line marks a mismatch. The viewport label shows fitted and requested painted size. An orange outline identifies an undersized glyph or incorrectly sized plate. Vectors retain their aspect ratio and use the longest measured painted dimension for sizing. The guides are off by default.
