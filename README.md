# VisionOS UI Library

A single-file Roblox UI library inspired by visionOS, built with layered glassmorphism, Dynamic Island morphing, damped spring physics, and a Bento card layout.

## Loadstring

```lua
local VisionOS = loadstring(game:HttpGet("[https://raw.githubusercontent.com/Edgarr1804/VisionOSLib/refs/heads/main/VisionOSLib.lua](https://raw.githubusercontent.com/Edgarr1804/VisionOSLib/refs/heads/main/VisionOSLib.lua)"))()
```

## Features

- **Layered Glassmorphism:** Translucent glass surfaces with gradient-lit rims, specular top highlights, accent washes, and dual shadows.
- **Dynamic Island Morphing:** Collapses into a floating pill with animated wave bars and hover peek. Notifications triggered while collapsed morph the pill into an inline alert banner with a progress bar.
- **Damped Spring Physics:** Sub-stepped harmonic oscillator smoothly animates window size, corner radius, and responsive viewport scaling.
- **Cursor-Reactive Rim Lighting:** Glass rim gradient dynamically follows the cursor on desktop.
- **Docking & Free Drag:** Snap-dock to the top center or left edge, or drag freely with automatic screen bounds clamping.
- **Mobile & Executor Support:** Auto-scales to fit desktop and mobile viewports, supports touch input, and safely wraps `cloneref` and `gethui`.
- **Clean Reload & Teardown:** Re-running automatically replaces older GUI instances, and `Window:Destroy()` disconnects all connections and loops.

## Full Example

```lua
local VisionOS = loadstring(game:HttpGet("[https://raw.githubusercontent.com/Edgarr1804/VisionOSLib/refs/heads/main/VisionOSLib.lua](https://raw.githubusercontent.com/Edgarr1804/VisionOSLib/refs/heads/main/VisionOSLib.lua)"))()

local Window = VisionOS:CreateWindow({
	Title = "VisionOS",
	Version = "V1",
	Size = Vector2.new(640, 420),
	ToggleKey = Enum.KeyCode.RightShift,
	Accent = "blue",
	Glass = "balanced",
	Dock = "top",
	StartExpanded = true,
})

local HomeTab = Window:AddTab({
	Id = "home",
	Title = "Home",
	Subtitle = "Main controls and settings",
	Icon = "grid",
})

local MainCard = HomeTab:AddCard({
	Title = "General",
	Description = "Example components using VisionOSLib.",
})

MainCard:AddToggle({
	Text = "Auto Mode",
	Default = false,
	Color = "green",
	Callback = function(state)
		Window:SetStatus(state and "ACTIVE" or "READY", state and "green" or "muted")
	end,
})

MainCard:AddSlider({
	Title = "Speed",
	Min = 16,
	Max = 100,
	Step = 1,
	Default = 16,
	Suffix = " studs/s",
	Callback = function(value)
		print("Speed:", value)
	end,
})

MainCard:AddCycle({
	Title = "Accent",
	Options = { "blue", "cyan", "emerald", "rose" },
	Default = "blue",
	Callback = function(theme)
		Window:SetAccent(theme)
	end,
})

MainCard:AddInput({
	Placeholder = "Type a message...",
	Callback = function(text, enterPressed)
		if enterPressed and text ~= "" then
			Window:Notify("Message", text, 3, "cyan")
		end
	end,
})

MainCard:AddButton({
	Text = "Send Notification",
	Accent = true,
	Callback = function()
		Window:Notify("VisionOS", "Library loaded successfully.", 3.2, "emerald")
	end,
})
```

## API Reference

### `VisionOS:CreateWindow(options)`

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `"VisionOS"` | Window title shown on the side rail and collapsed pill. |
| `Version` | `string` | `"V1"` | Version tag displayed under the rail title. |
| `Size` | `Vector2` | `Vector2.new(640, 420)` | Base window size (auto-scaled to viewport). |
| `Name` | `string` | `"VisionOS_UI"` | `ScreenGui` name. Replaces any existing GUI with the same name. |
| `ToggleKey` | `Enum.KeyCode` | `Enum.KeyCode.RightShift` | Keybind to hide or show the UI. |
| `TopY` | `number` | `14` | Top vertical offset in pixels when docked to `"top"`. |
| `StartExpanded` | `boolean` | `true` | Set to `false` to start collapsed as a Dynamic Island pill. |
| `Dock` | `string` | `"top"` | Initial dock position: `"top"` or `"left"`. |
| `Accent` | `string` | `"blue"` | Accent color theme: `"blue"`, `"cyan"`, `"emerald"`, or `"rose"`. |
| `Glass` | `string` | `"balanced"` | Glass opacity preset: `"clear"`, `"balanced"`, or `"deep"`. |

### Window Methods

| Method | Parameters | Description |
| :--- | :--- | :--- |
| `Window:AddTab(opts)` | `table` | Adds a navigation tab to the left rail and returns a `Tab` object. |
| `Window:SetExpanded(expand)` | `boolean` | Expands the card view or collapses it into the Dynamic Island pill. |
| `Window:SetHidden(hide)` | `boolean` | Hides the UI and displays a `Show UI` chip at the top right. |
| `Window:SetToggleKey(key)` | `Enum.KeyCode` | Changes the hide/show keybind at runtime. |
| `Window:SetStatus(text, color)` | `string, string \| Color3` | Updates the status badge, indicator dot, and pill label. |
| `Window:SetAccent(themeKey)` | `string` | Switches the active accent theme (`"blue"`, `"cyan"`, `"emerald"`, `"rose"`). |
| `Window:SetGlass(presetKey)` | `string` | Switches glass opacity (`"clear"`, `"balanced"`, `"deep"`). |
| `Window:SetDock(mode)` | `string` | Re-docks the window to `"top"` or `"left"`. |
| `Window:Notify(title, text, duration, accent)` | `string, string, number?, (string \| Color3)?` | Shows a toast notification when expanded, or a Dynamic Island alert when collapsed. Default duration: `3.2`s. |
| `Window:Destroy()` | none | Cleans up all active events, loops, and GUI instances. |

### `Window:AddTab(options)`

Returns a `Tab` object (`Tab.Page` references the underlying `ScrollingFrame`).

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Id` | `string` | `"tab_N"` | Unique tab identifier. |
| `Title` | `string` | `"Tab"` | Tab name in the rail and page header. |
| `Subtitle` | `string` | `""` | Subtitle displayed below the page header title. |
| `Icon` | `string` | `"grid"` | Built-in icon: `"grid"`, `"list"`, `"user"`, `"music"`, `"spark"`, `"mic"`, or default sliders glyph. |

### `Tab:AddCard(options)`

Returns a `Card` object (`Card.Frame` references the underlying `Frame`).

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Title` | `string` | `nil` | Optional card header text. |
| `Description` | `string` | `nil` | Optional description below the card title. |

### Card Components

- **`Card:AddButton({ Text, Accent, Callback })`** — Returns `TextButton`. Set `Accent = true` to style with the active accent color.
- **`Card:AddToggle({ Text, Default, Color, Callback })`** — Returns `{ Set(self, value), Get(), Button }`.
- **`Card:AddSlider({ Title, Min, Max, Step, Default, Suffix, Callback })`** — Draggable slider with `-`/`+` buttons and automatic decimal formatting from `Step`. Returns `{ Set(self, value), Get(), refreshTheme() }`.
- **`Card:AddInput({ Placeholder, Default, Callback })`** — Fires `Callback(text, enterPressed)` on `FocusLost`. Returns `TextBox`.
- **`Card:AddCycle({ Title, Options, Default, Callback })`** — Cycles through `Options` on click. `Default` accepts an index or matching value. Returns `{ Set(self, indexOrValue), Get(), Button }`.

## Themes & Presets

Built-in tables are exposed via `VisionOS.Colors`, `VisionOS.Themes`, and `VisionOS.GlassPresets`.

- **Accent Themes:** `"blue"`, `"cyan"`, `"emerald"`, `"rose"`
- **Glass Presets:** `"clear"`, `"balanced"`, `"deep"`
- **Color Parameters:** Methods accepting a color (`SetStatus`, `Notify`, `AddToggle`) support any accent key, `"green"`, `"amber"`, `"yellow"`, `"red"`, `"muted"`, or a custom `Color3`.

## Controls

- **Drag:** Grab the top header, side rail header, bottom grab bar, or collapsed pill.
- **Snap-Dock:** Drag near the active dock edge to snap back into place.
- **Collapse / Expand:** Click `–` or double-click the bottom grab bar to collapse. Click the pill or chevron button to expand.
- **Hide / Restore:** Click `×` or press `ToggleKey` (`RightShift` by default). Click `Show UI` or press the keybind again to restore.
