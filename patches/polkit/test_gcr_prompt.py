#!/usr/bin/env python3
"""Isolated end-to-end GcrSystemPrompter test for io.elementary.desktop.agent-polkit.

Run inside `agent-gui run -- dbus-run-session python3 test_gcr_prompt.py <binary>`.
Never touches real session D-Bus, system Polkit, gnome-keyring-daemon, or wayland-0.
"""
import os
import subprocess
import sys
import time
import gi

gi.require_version("Gio", "2.0")
gi.require_version("GLib", "2.0")
gi.require_version("Gcr", "4")
from gi.repository import Gio, GLib, Gcr


def run_xdo(*args):
    r = subprocess.run(["xdotool", *args], capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()


def find_agent_windows(pid):
    rc, out, _ = run_xdo("search", "--onlyvisible", "--pid", str(pid))
    if rc != 0 or not out:
        return []
    return [w for w in out.splitlines() if w.strip()]


def window_info(wid):
    _, name, _ = run_xdo("getwindowname", wid)
    _, geom, _ = run_xdo("getwindowgeometry", "--shell", wid)
    g = dict(line.split("=", 1) for line in geom.splitlines() if "=" in line)
    return {"id": wid, "name": name, "geom": g}


def pump_until(cond, timeout_s=4.0, step_s=0.05):
    ctx = GLib.MainContext.default()
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        while ctx.pending():
            ctx.iteration(False)
        if cond():
            return True
        time.sleep(step_s)
    while ctx.pending():
        ctx.iteration(False)
    return cond()


def wait_for_bus_name(conn, name, timeout_s=5.0):
    def owned():
        res = conn.call_sync(
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
            "NameHasOwner",
            GLib.Variant("(s)", (name,)),
            GLib.VariantType("(b)"),
            Gio.DBusCallFlags.NONE,
            1000,
            None,
        )
        return res.unpack()[0]
    return pump_until(owned, timeout_s=timeout_s)


def do_password_async(prompt, title, desc, msg, warning, action_fn, timeout_s=4.0):
    prompt.set_title(title)
    prompt.set_description(desc)
    prompt.set_message(msg)
    prompt.set_warning(warning)
    prompt.set_cancel_label("Cancel")
    prompt.set_continue_label("Unlock")

    cancellable = Gio.Cancellable()
    done = {"finished": False, "result": None, "error": None}

    def on_done(obj, res):
        try:
            done["result"] = obj.password_finish(res)
        except GLib.Error as e:
            done["error"] = f"{e.domain}:{e.code}:{e.message}"
        done["finished"] = True

    prompt.password_async(cancellable, on_done)
    action_fn(done, cancellable, prompt)
    ok = pump_until(lambda: done["finished"], timeout_s=timeout_s)
    return ok, done


def do_confirm_async(prompt, title, desc, msg, action_fn, timeout_s=4.0):
    prompt.set_title(title)
    prompt.set_description(desc)
    prompt.set_message(msg)
    prompt.set_cancel_label("Cancel")
    prompt.set_continue_label("Continue")

    cancellable = Gio.Cancellable()
    done = {"finished": False, "result": None, "error": None}

    def on_done(obj, res):
        try:
            done["result"] = obj.confirm_finish(res)
        except GLib.Error as e:
            done["error"] = f"{e.domain}:{e.code}:{e.message}"
        done["finished"] = True

    prompt.confirm_async(cancellable, on_done)
    action_fn(done, cancellable, prompt)
    ok = pump_until(lambda: done["finished"], timeout_s=timeout_s)
    return ok, done


def click_dialog_button(wid, dx_from_right, dy_from_bottom):
    info = window_info(wid)
    g = info["geom"]
    x = int(g["X"]) + int(g["WIDTH"]) - dx_from_right
    y = int(g["Y"]) + int(g["HEIGHT"]) - dy_from_bottom
    run_xdo("mousemove", "--sync", str(x), str(y))
    run_xdo("click", "1")
    return x, y


def main():
    binary = sys.argv[1]
    label = sys.argv[2] if len(sys.argv) > 2 else os.path.basename(binary)
    save_shots = len(sys.argv) > 3
    shot_dir = sys.argv[3] if save_shots else None

    env = os.environ.copy()
    env.pop("GNOME_KEYRING_CONTROL", None)
    env["DBUS_SYSTEM_BUS_ADDRESS"] = "unix:path=/nonexistent"
    env["GDK_BACKEND"] = "x11"
    env["GDK_DEBUG"] = "no-portals"
    env["GTK_USE_PORTAL"] = "0"
    env["ADW_DISABLE_PORTAL"] = "1"
    env["NO_AT_BRIDGE"] = "1"
    # Keep locale deterministic for labels/logs
    env["LC_ALL"] = "C"

    print(f"=== Testing [{label}] {binary} ===")
    print(f"DISPLAY={env.get('DISPLAY')} DBUS_SESSION={env.get('DBUS_SESSION_BUS_ADDRESS')}")
    assert env.get("DISPLAY") == ":99", f"Refusing to run on non-isolated DISPLAY={env.get('DISPLAY')}"

    proc = subprocess.Popen(
        [binary],
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    try:
        conn = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        if not wait_for_bus_name(conn, "org.gnome.keyring.SystemPrompter", 5.0):
            raise RuntimeError("SystemPrompter did not register on private session bus")
        print("OK: org.gnome.keyring.SystemPrompter registered")

        # Open a GcrSystemPrompt targeting the private bus name
        res = {"prompt": None, "error": None, "done": False}
        def on_open(obj, ares):
            try:
                res["prompt"] = Gcr.SystemPrompt.open_for_prompter_finish(ares) if hasattr(Gcr.SystemPrompt, "open_for_prompter_finish") else None
            except Exception as e:
                res["error"] = repr(e)
            res["done"] = True

        # Use sync open in thread? No, SystemPrompt.open_for_prompter runs a nested main context cleanly
        prompt = Gcr.SystemPrompt.open_for_prompter("org.gnome.keyring.SystemPrompter", 15, None)
        print("OK: Gcr.SystemPrompt opened")

        # --- Test 1: 1st prompt (wrong1) + blank-click check ---
        def act_pw1(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "win1 did not appear"
            time.sleep(0.35)
            wins = find_agent_windows(proc.pid)
            print(f"[T1-pw1] visible_windows={len(wins)} details={[window_info(w) for w in wins]}")
            if shot_dir:
                subprocess.run(["agent-gui", "screenshot", f"{shot_dir}/{label}_t1_pw1.png"], check=False)

            # Click outside dialog on blank desktop (20, 20)
            run_xdo("mousemove", "--sync", "20", "20")
            run_xdo("click", "1")
            pump_until(lambda: done["finished"], 0.4)
            wins_after_out = find_agent_windows(proc.pid)
            print(f"[T1-after-click-outside] finished={done['finished']} visible_windows={len(wins_after_out)}")

            # Click blank area inside top-left padding of dialog
            if not done["finished"] and wins_after_out:
                w = wins_after_out[-1]
                info = window_info(w)
                x = int(info["geom"]["X"]) + 15
                y = int(info["geom"]["Y"]) + 15
                run_xdo("mousemove", "--sync", str(x), str(y))
                run_xdo("click", "1")
                pump_until(lambda: done["finished"], 0.4)
                print(f"[T1-after-click-inside-blank] finished={done['finished']} visible_windows={len(find_agent_windows(proc.pid))}")

            if not done["finished"]:
                # Test auto-focus by typing directly WITHOUT clicking entry!
                # First re-focus window via WM if our outside click unfocused it
                w = find_agent_windows(proc.pid)[-1]
                run_xdo("windowfocus", "--sync", w)
                time.sleep(0.15)
                run_xdo("type", "--clearmodifiers", "wrong1")
                time.sleep(0.1)
                run_xdo("key", "Return")

        ok1, d1 = do_password_async(prompt, "Test Unlock", "Enter password", "Attempt 1", None, act_pw1)
        time.sleep(0.35)
        wins_after1 = find_agent_windows(proc.pid)
        print(f"[T1-result] completed={ok1} result={d1['result']!r} error={d1['error']!r} wins_after={len(wins_after1)}")

        # --- Test 2: 2nd prompt (retry after wrong pw -> wrong2) ---
        def act_pw2(done, cancellable, p):
            pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 2.0)
            time.sleep(0.35)
            wins = find_agent_windows(proc.pid)
            print(f"[T2-pw2] visible_windows={len(wins)} details={[window_info(w) for w in wins]}")
            if shot_dir:
                subprocess.run(["agent-gui", "screenshot", f"{shot_dir}/{label}_t2_pw2.png"], check=False)
            # On patched (1 window), type directly WITHOUT calling windowfocus to test auto-focus!
            # On orig (2 windows), focus newest window to prove button/Return deadlock isn't just focus.
            if wins and len(wins) > 1:
                w = wins[-1]
                run_xdo("windowactivate", "--sync", w)
                run_xdo("windowfocus", "--sync", w)
                time.sleep(0.15)
            if wins:
                run_xdo("type", "--clearmodifiers", "wrong2")
                time.sleep(0.1)
                run_xdo("key", "Return")
            if not pump_until(lambda: done["finished"], 1.5) and wins:
                # Also try clicking Unlock button (55px from right, 28px from bottom)
                bx, by = click_dialog_button(wins[-1], 55, 28)
                print(f"[T2-pw2] Return did not finish; clicked Unlock ({bx},{by})")
            if not pump_until(lambda: done["finished"], 1.0) and wins:
                # Also try clicking Cancel button (149px from right, 28px from bottom)
                bx, by = click_dialog_button(wins[-1], 149, 28)
                print(f"[T2-pw2] Unlock click did not finish; clicked Cancel ({bx},{by})")
            if not pump_until(lambda: done["finished"], 1.0) and wins:
                run_xdo("key", "Escape")
                print("[T2-pw2] Cancel click did not finish; pressed Escape")

        ok2, d2 = do_password_async(prompt, "Test Unlock", "Enter password", "Attempt 2", "Incorrect password", act_pw2, timeout_s=2.5)
        time.sleep(0.35)
        wins_after2 = find_agent_windows(proc.pid)
        print(f"[T2-result] completed={ok2} result={d2['result']!r} error={d2['error']!r} wins_after={len(wins_after2)}")

        if not ok2:
            print("STOPPING after T2 deadlock (expected on unpatched 8.1.0)")
            prompt.close()
            pump_until(lambda: False, 0.3)
            print(f"[After-prompt-close] visible_windows={len(find_agent_windows(proc.pid))}")
            return

        # --- Test 3: 3rd prompt (retry #2 -> correct3) ---
        def act_pw3(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "win3 did not appear"
            time.sleep(0.35)
            wins = find_agent_windows(proc.pid)
            print(f"[T3-pw3] visible_windows={len(wins)}")
            # Do NOT call windowfocus here — verify real auto-focus on freshly mapped retry dialog!
            run_xdo("type", "--clearmodifiers", "correct3")
            time.sleep(0.1)
            run_xdo("key", "Return")

        ok3, d3 = do_password_async(prompt, "Test Unlock", "Enter password", "Attempt 3", "Still incorrect", act_pw3)
        time.sleep(0.35)
        wins_after3 = find_agent_windows(proc.pid)
        print(f"[T3-result] completed={ok3} result={d3['result']!r} error={d3['error']!r} wins_after={len(wins_after3)}")

        # --- Test 4: 4th prompt (cancel via Cancel button) ---
        def act_pw4(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "win4 did not appear"
            time.sleep(0.35)
            wins = find_agent_windows(proc.pid)
            print(f"[T4-cancel] visible_windows={len(wins)}")
            bx, by = click_dialog_button(wins[-1], 149, 28)
            print(f"[T4-cancel] clicked Cancel ({bx},{by})")

        ok4, d4 = do_password_async(prompt, "Test Unlock", "Enter password", "Attempt 4 (cancel)", None, act_pw4)
        time.sleep(0.35)
        wins_after4 = find_agent_windows(proc.pid)
        print(f"[T4-result] completed={ok4} result={d4['result']!r} error={d4['error']!r} wins_after={len(wins_after4)}")

        # --- Test 5: confirm_async twice (Continue via button click, then Cancel via Escape) ---
        def act_c1(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "confirm1 did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T5-confirm1] visible_windows={len(wins)}")
            bx, by = click_dialog_button(wins[-1], 55, 28)
            print(f"[T5-confirm1] clicked Continue ({bx},{by})")

        ok5a, d5a = do_confirm_async(prompt, "Confirm", "Continue?", "Confirm attempt 1", act_c1)
        time.sleep(0.3)
        wins_after5a = find_agent_windows(proc.pid)
        print(f"[T5a-result] completed={ok5a} result={d5a['result']!r} error={d5a['error']!r} wins_after={len(wins_after5a)}")

        def act_c2(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "confirm2 did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T5-confirm2] visible_windows={len(wins)}")
            run_xdo("key", "Escape")

        ok5b, d5b = do_confirm_async(prompt, "Confirm", "Continue?", "Confirm attempt 2", act_c2)
        time.sleep(0.3)
        wins_after5b = find_agent_windows(proc.pid)
        print(f"[T5b-result] completed={ok5b} result={d5b['result']!r} error={d5b['error']!r} wins_after={len(wins_after5b)}")

        # --- Test 6: external cancellable.cancel() mid-prompt ---
        def act_cancel_ext(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "ext-cancel win did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T6-ext-cancel] visible_windows={len(wins)}")
            cancellable.cancel()

        ok6, d6 = do_password_async(prompt, "Test Cancel", "External cancel", "Cancel me", None, act_cancel_ext)
        time.sleep(0.35)
        wins_after6 = find_agent_windows(proc.pid)
        print(f"[T6-result] completed={ok6} result={d6['result']!r} error={d6['error']!r} wins_after={len(wins_after6)}")

        # --- Test 7: external prompt.close() mid-prompt ---
        prompt.close()
        time.sleep(0.2)
        prompt2 = Gcr.SystemPrompt.open_for_prompter("org.gnome.keyring.SystemPrompter", 15, None)
        def act_close_ext(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "ext-close win did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T7-ext-close] visible_windows={len(wins)}")
            p.close()

        ok7, d7 = do_password_async(prompt2, "Test Close", "External close", "Close me", None, act_close_ext)
        time.sleep(0.35)
        wins_after7 = find_agent_windows(proc.pid)
        print(f"[T7-result] completed={ok7} result={d7['result']!r} error={d7['error']!r} wins_after={len(wins_after7)}")

        # --- Test 8: Escape key on initial password dialog (fresh prompt3) ---
        prompt3 = Gcr.SystemPrompt.open_for_prompter("org.gnome.keyring.SystemPrompter", 15, None)
        def act_esc(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "esc win did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T8-esc] visible_windows={len(wins)}")
            run_xdo("key", "Escape")

        ok8, d8 = do_password_async(prompt3, "Test Esc", "Press Escape", "Esc me", None, act_esc)
        time.sleep(0.3)
        wins_after8 = find_agent_windows(proc.pid)
        print(f"[T8-result] completed={ok8} result={d8['result']!r} error={d8['error']!r} wins_after={len(wins_after8)}")

        # --- Test 9: Empty password submit (Return with empty entry -> '' vs Cancel None) ---
        def act_empty(done, cancellable, p):
            assert pump_until(lambda: len(find_agent_windows(proc.pid)) >= 1, 3.0), "empty win did not appear"
            time.sleep(0.3)
            wins = find_agent_windows(proc.pid)
            print(f"[T9-empty-submit] visible_windows={len(wins)}")
            run_xdo("key", "Return")

        ok9, d9 = do_password_async(prompt3, "Test Empty", "Submit empty", "Empty pw", None, act_empty)
        time.sleep(0.3)
        wins_after9 = find_agent_windows(proc.pid)
        print(f"[T9-result] completed={ok9} result={d9['result']!r} error={d9['error']!r} wins_after={len(wins_after9)}")
        prompt3.close()
        time.sleep(0.2)

    finally:
        proc.terminate()
        try:
            out, err = proc.communicate(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
            out, err = proc.communicate()
        print(f"--- agent exit={proc.returncode} ---")
        if err.strip():
            print("STDERR:\n" + "\n".join(err.strip().splitlines()[-30:]))


if __name__ == "__main__":
    main()
