const Applet = imports.ui.applet;
const ByteArray = imports.byteArray;
const Clutter = imports.gi.Clutter;
const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;
const Lang = imports.lang;
const Mainloop = imports.mainloop;
const Meta = imports.gi.Meta;
const Settings = imports.ui.settings;
const St = imports.gi.St;

const RECONNECT_SECONDS = 2;

const WINDOW_TYPES = {
    [Meta.WindowType.NORMAL]: "NORMAL",
    [Meta.WindowType.DESKTOP]: "DESKTOP",
    [Meta.WindowType.DOCK]: "DOCK",
};

class EffectWindowTitleApplet extends Applet.TextApplet {
    constructor(orientation, panel_height, instance_id) {
        super(orientation, panel_height, instance_id);
        this.settings = new Settings.AppletSettings(
            this, "effect-window-title@f15u", instance_id);

        this.settings.bind("title-mode", "title_mode");
        this.settings.bind("max-length", "max_length");
        this.settings.bind("empty-text", "empty_text");

        this._connection = null;
        this._connected = false;
        this._tracked = new Map();
        this._snapshot_pending = false;

        this.set_applet_label(this.empty_text);

        this._displaySignals = [
            global.display.connect("notify::focus-window",
                Lang.bind(this, this._request_snapshot)),
            global.display.connect("window-created",
                Lang.bind(this, this._on_window_created)),
        ];
        this._wmSignals = [
            global.window_manager.connect("switch-workspace",
                Lang.bind(this, this._request_snapshot)),
        ];

        for (const actor of global.get_window_actors())
            this._track(actor.meta_window);

        this.settings.connect("settings-changed", Lang.bind(this, function() {
            this._push_settings();
            this._request_snapshot();
        }));

        this._connect();
    }

    // -- transport (same NDJSON protocol as cornerbar shim) ---------------

    _socket_path() {
        return GLib.getenv("EFFECT_CINNAMON_SOCKET") ||
            ((GLib.getenv("XDG_RUNTIME_DIR") || "/tmp") + "/effect-cinnamon.sock");
    }

    _connect() {
        if (this._connected)
            return;
        try {
            const client = new Gio.SocketClient();
            const addr = Gio.UnixSocketAddress.new_with_type(
                this._socket_path(), Gio.UnixSocketAddressType.PATH);
            this._connection = client.connect(addr, null);
            this._connected = true;
            this._read_next();
            this._push_settings();
            this._snapshot();
        } catch (e) {
            this._schedule_reconnect();
        }
    }

    _schedule_reconnect() {
        this._connected = false;
        this._connection = null;
        Mainloop.timeout_add_seconds(RECONNECT_SECONDS, Lang.bind(this, function() {
            this._connect();
            return false;
        }));
    }

    _send(obj) {
        if (!this._connected || !this._connection)
            return false;
        try {
            const bytes = ByteArray.fromString(JSON.stringify(obj) + "\n");
            this._connection.get_output_stream().write_all(bytes, null);
            return true;
        } catch (e) {
            this._schedule_reconnect();
            return false;
        }
    }

    _read_next() {
        if (!this._connected || !this._connection)
            return;
        const stream = new Gio.DataInputStream({
            base_stream: this._connection.get_input_stream(),
        });
        stream.read_line_async(GLib.PRIORITY_DEFAULT, null, Lang.bind(this, function(s, res) {
            let line = null;
            try {
                [line] = s.read_line_finish(res);
            } catch (e) {
                this._schedule_reconnect();
                return;
            }
            if (line === null) {
                this._schedule_reconnect();
                return;
            }
            this._on_command(line);
            this._read_next();
        }));
    }

    _on_command(line) {
        let cmd = null;
        try {
            cmd = JSON.parse(ByteArray.toString(line));
        } catch (e) {
            return;
        }
        if (cmd && cmd._tag === "set-label")
            this.set_applet_label(cmd.text);
    }

    _push_settings() {
        this._send({
            _tag: "title-settings",
            atMs: GLib.get_monotonic_time() / 1000,
            settings: {
                mode: this.title_mode,
                maxLength: this.max_length,
                emptyText: this.empty_text,
            },
        });
    }

    // -- window tracking: daemon owns the label ---------------------------

    _describe(meta_window, focus_window) {
        let workspace = 0;
        try {
            const ws = meta_window.get_workspace();
            workspace = ws !== null ? ws.index() : global.screen.get_active_workspace_index();
        } catch (e) {
            workspace = 0;
        }
        let appId = "unknown";
        try {
            appId = meta_window.get_gtk_application_id() ||
                meta_window.get_wm_class_instance() ||
                meta_window.get_wm_class() || "unknown";
        } catch (e) {
        }
        let title = "";
        try {
            title = meta_window.get_title() || "";
        } catch (e) {
        }
        return {
            id: meta_window.get_id(),
            appId,
            title,
            monitor: meta_window.get_monitor(),
            workspace,
            windowType: WINDOW_TYPES[meta_window.get_window_type()] || "OTHER",
            focused: meta_window === focus_window,
        };
    }

    _request_snapshot() {
        if (this._snapshot_pending)
            return;
        this._snapshot_pending = true;
        Mainloop.idle_add(Lang.bind(this, function() {
            this._snapshot_pending = false;
            this._snapshot();
            return false;
        }));
    }

    _snapshot() {
        const windows = [];
        let focus_window = null;
        try {
            focus_window = global.display.focus_window;
        } catch (e) {
        }
        try {
            for (const actor of global.get_window_actors()) {
                if (!actor.meta_window)
                    continue;
                try {
                    windows.push(this._describe(actor.meta_window, focus_window));
                } catch (e) {
                    // One broken window never kills the whole snapshot.
                }
            }
        } catch (e) {
            return;
        }
        if (!this._send({ _tag: "windows", atMs: GLib.get_monotonic_time() / 1000, windows }))
            this._label_local(windows);
    }

    _on_window_created(display, meta_window) {
        this._track(meta_window);
        this._request_snapshot();
    }

    _track(meta_window) {
        if (!meta_window || this._tracked.has(meta_window.get_id()))
            return;
        const ids = [];
        try {
            ids.push(meta_window.connect("notify::title",
                Lang.bind(this, this._request_snapshot)));
            ids.push(meta_window.connect("unmanaged", Lang.bind(this, function() {
                this._untrack(meta_window);
                this._request_snapshot();
            })));
            ids.push(meta_window.connect("notify::appears-focused",
                Lang.bind(this, this._request_snapshot)));
        } catch (e) {
        }
        this._tracked.set(meta_window.get_id(), [meta_window, ids]);
    }

    _untrack(meta_window) {
        const entry = this._tracked.get(meta_window.get_id());
        if (!entry)
            return;
        const [win, ids] = entry;
        for (const id of ids) {
            try {
                win.disconnect(id);
            } catch (e) {
            }
        }
        this._tracked.delete(meta_window.get_id());
    }

    // -- local fallback when daemon down ----------------------------------

    _label_local(windows) {
        if (this.title_mode === "none") {
            this.set_applet_label("");
            return;
        }
        const focused = windows.find((w) => w.focused && w.windowType === "NORMAL") || null;
        if (focused === null) {
            this.set_applet_label(this.empty_text);
            return;
        }
        const raw = this.title_mode === "app-name" ? focused.appId : focused.title;
        const points = Array.from(raw);
        this.set_applet_label(
            this.max_length > 0 && points.length > this.max_length
                ? points.slice(0, this.max_length - 1).join("") + "…"
                : raw,
        );
    }

    on_applet_removed_from_panel() {
        for (const id of this._displaySignals) {
            try {
                global.display.disconnect(id);
            } catch (e) {
            }
        }
        for (const id of this._wmSignals) {
            try {
                global.window_manager.disconnect(id);
            } catch (e) {
            }
        }
        for (const [, [win, ids]] of this._tracked) {
            for (const id of ids) {
                try {
                    win.disconnect(id);
                } catch (e) {
                }
            }
        }
        this._tracked.clear();
        try {
            if (this._connection)
                this._connection.close(null);
        } catch (e) {
        }
    }
}

function main(metadata, orientation, panel_height, instance_id) {
    return new EffectWindowTitleApplet(orientation, panel_height, instance_id);
}
