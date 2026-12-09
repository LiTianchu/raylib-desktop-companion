const std = @import("std");

const Hook = *opaque {};
const HookProc = *const fn (c_int, usize, isize) callconv(.winapi) isize;
extern "user32" fn GetAsyncKeyState(key: c_int) callconv(.winapi) c_short;
extern "user32" fn SetWindowsHookExW(kind: c_int, callback: HookProc, module: ?*anyopaque, thread_id: u32) callconv(.winapi) ?Hook;
extern "user32" fn CallNextHookEx(hook: ?Hook, code: c_int, message: usize, data: isize) callconv(.winapi) isize;
extern "user32" fn UnhookWindowsHookEx(hook: Hook) callconv(.winapi) c_int;
extern "kernel32" fn GetModuleHandleW(name: ?[*:0]const u16) callconv(.winapi) ?*anyopaque;

const WH_MOUSE_LL = 14;
const WM_MOUSEWHEEL = 0x020A;
const WM_MOUSEHWHEEL = 0x020E;
const key_count = 256;

pub const repeat_interval_sec: f64 = 0.15;

var wheel_pending = false;

fn mouseHook(code: c_int, message: usize, data: isize) callconv(.winapi) isize {
    if (code >= 0 and (message == WM_MOUSEWHEEL or message == WM_MOUSEHWHEEL)) {
        wheel_pending = true;
    }
    return CallNextHookEx(null, code, message, data);
}

pub const Activity = struct {
    is_down: bool,
    triggered: bool,
};

const State = struct {
    previous_down: [key_count]bool = @splat(false),
    next_repeat_at: f64 = 0,
    next_scroll_at: f64 = 0,

    fn update(self: *State, down: *const [key_count]bool, scrolled: bool, now: f64) Activity {
        var is_down = false;
        var pressed = false;
        for (down, &self.previous_down) |current, *previous| {
            is_down = is_down or current;
            pressed = pressed or (current and !previous.*);
            previous.* = current;
        }

        const held = is_down and now >= self.next_repeat_at;
        if (pressed or held) self.next_repeat_at = now + repeat_interval_sec;

        const scroll = scrolled and now >= self.next_scroll_at;
        if (scroll) self.next_scroll_at = now + repeat_interval_sec;

        return .{ .is_down = is_down, .triggered = pressed or held or scroll };
    }
};

pub const Listener = struct {
    hook: Hook,
    state: State = .{},

    pub fn init() error{MouseHookInstallationFailed}!Listener {
        wheel_pending = false;
        const hook = SetWindowsHookExW(WH_MOUSE_LL, mouseHook, GetModuleHandleW(null), 0) orelse
            return error.MouseHookInstallationFailed;
        return .{ .hook = hook };
    }

    pub fn deinit(self: *Listener) void {
        _ = UnhookWindowsHookEx(self.hook);
        wheel_pending = false;
    }

    pub fn poll(self: *Listener, now: f64) Activity {
        var down: [key_count]bool = @splat(false);
        // Virtual keys include keyboard keys and all five mouse buttons.
        for (1..0xFF) |key| {
            down[key] = GetAsyncKeyState(@intCast(key)) < 0;
        }
        const scrolled = wheel_pending;
        wheel_pending = false;
        return self.state.update(&down, scrolled, now);
    }
};
