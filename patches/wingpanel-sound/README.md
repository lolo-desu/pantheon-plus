# Wingpanel Sound Indicator Plus (`libsound.so`)

Enhances `elementary/wingpanel-indicator-sound` (GTK4 / Granite 7 / `wingpanel-9`) with two improvements:

## 1. Fix Duplicate MPRIS Media Player Stacking Bug

### Root Cause
In upstream `wingpanel-indicator-sound`'s GTK4 port (`src/Widgets/PlayerList.vala`):
- `PlayerList` places `PlayerRow` (a `Gtk.Box`, not a `Gtk.ListBoxRow`) inside a `Gtk.ListBox`.
- GTK4 automatically wraps non-row children in an internal `Gtk.ListBoxRow`, so `widg.get_parent ()` is the wrapper `Gtk.ListBoxRow`, not `listbox`.
- When a browser (e.g. Firefox playing/switching Bilibili tabs) releases its MPRIS bus name, `destroy_iface()` called `listbox.remove (widg)`. GTK4 rejected this with `Tried to remove non-child`, leaving the old `PlayerRow` permanently stuck in the UI while `ifaces.remove (name)` removed it from the tracking map.
- Additionally, `PlayerRow` never disconnected its `properties_changed` D-Bus signal handler on removal and didn't null-check `client.player.metadata`, causing every leaked zombie row to simultaneously update to the newest track and spam `g_hash_table_contains: assertion 'hash_table != NULL' failed`.

### Fix
- Explicitly wrap every `PlayerRow` in a non-activatable/non-selectable `Gtk.ListBoxRow` (with `visible` bound to the child `PlayerRow`) and remove the wrapper row cleanly in `remove_from_listbox()`.
- Track and disconnect `properties_changed` signal handlers in `PlayerRow.disconnect_client()` / `dispose()`, and guard null `client` / `metadata` / `playback_status`.
- Track pending debounced `NameOwnerChanged` add timers (`pending_adds`), cancel them immediately on bus disappearance/re-appearance, verify `NameHasOwner` before adding, and deduplicate by bus name, prefix, and unique D-Bus owner (`bus_owners`).

## 2. Native Per-Application Volume Mixer (多应用音量调整)

- **PulseAudio / PipeWire-Pulse `SINK_INPUT` Backend** (`src/AppStream.vala`, `src/Services/PulseAudioManager.vala`):
  - Splits `SINK` vs `SINK_INPUT` subscription handling (fixing an upstream bug where `SINK_INPUT` events queried `get_sink_info_by_index`).
  - Enumerates active playback streams via `get_sink_input_info_list()` and updates in real time on `NEW` / `CHANGE` / `REMOVE` events with zero polling.
  - Filters out event sounds (`media.role == "event"`), peak-detect monitors, self streams, and non-writable volume streams.
  - Resolves friendly display names and app icons (`DesktopAppInfo` + icon theme lookup + fallback) and preserves multi-channel balance via `pa_cvolume_scale()`.
- **Native GTK4 / Granite 7 UI** (`src/Widgets/AppVolumeMixer.vala`, `src/Widgets/AppVolumeRow.vala`, `data/indicator.css`):
  - Auto-hidden when zero audio applications are active.
  - Scrollable (`max_content_height = 220`, `hscrollbar_policy = NEVER`) when many streams are active.
  - Per-app mute toggle pill button (matching master `device-scale` geometry), ellipsized app title + full app/media tooltip, tabular-nums percentage readout, and smooth horizontal slider with feedback-loop prevention (`updating_from_pa`).

## Install / Uninstall

```bash
./build-and-install.sh
./uninstall.sh
```
