# Tide station desktop and phone holdout

Studio 0.749.0.7491426 rendered this original [tide-station spec](../../fixtures/ui-holdout/tide-station.spec.json) on December 1, 2026 (Pacific). The layout uses a centered card with a maximum width, a gradient gauge, an anchored marker, text and a horizontal list. The spec was written before the captures, independently of the three simulator references. The captures did not inform changes to the toolkit.

| Edit-mode viewport | Logical px | Studio JPEG px | GuiObjects within 1 logical px | Readout mean ΔE76 | Readout pixels with ΔE76 <10 | Gauge pixels with ΔE76 <10 |
|---|---:|---:|---:|---:|---:|---:|
| [Desktop](desktop.jpg) | 1054 × 747 | 1523 × 1080 | 13/13 | 2.07 | 96.5% | 98.6% |
| [iPhone 7 portrait](phone.jpg) | 375 × 667 | 607 × 1080 | 13/13 | 2.87 | 95.3% | 99.1% |

The maximum rectangle error was below 0.0001 logical px at each size. The readout measured 504 × 244 on desktop and 322.5 × 244 on the phone preset. The pixel comparison covers the full readout rectangle, including corners, text and the gauge. It excludes the surrounding solid background. The gauge is scored separately to catch color and gradient errors. On this machine the offline renderer used Pillow's default font for SourceSansPro. The station title's mean ΔE76 was 4.91 on desktop and 8.57 on phone. Fonts installed on the machine can change the paint scores.

## Reproduce

With Lune 0.10.5 on PATH and Pillow and NumPy installed, run the test from the repository root.

```sh
python3 -m unittest -v tests.test_ui_holdout
```

The test builds the spec once per viewport. It checks every GUI path, class and rectangle against [Studio's measurements](studio-rects.json), then renders the offline tree at the matching JPEG dimensions. The regression thresholds require all rectangles within 1 logical px, full pixel coverage of both crops, at least 90% of readout pixels below ΔE76 10 and at least 95% of gauge pixels below that value. Removing the marker or changing the gauge fill to solid red in a temporary copy made the test fail at both sizes.

To collect fresh Studio evidence, open an unpublished local place containing the repository's StyleKit and StyleKitTypes ModuleScripts as siblings. Decode the fixture JSON into `spec` using HttpService. In Edit mode run `require(StyleKit).new(spec):build(spec.root, game.StarterGui)`, substituting the ModuleScript reference for `StyleKit`. Let Studio render a frame. Record `CurrentCamera.ViewportSize` and each GuiObject's full path, class, AbsolutePosition and AbsoluteSize. With the default desktop setting, size the viewport to 1054 × 747 and take a Studio screen capture. Select the built-in iPhone 7, portrait, Actual Resolution, then verify the camera reports 375 × 667 before collecting the second set. Restore the default device when finished. [Studio Device Simulator API](https://create.roblox.com/docs/reference/engine/classes/StudioDeviceSimulatorService)

This covers one native UI state at two sizes in the Studio editor. Physical devices, touch interactions, Play mode, asset uploads and an agent rebuilding an unseen screenshot were outside the test.
