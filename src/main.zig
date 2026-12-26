const std = @import("std");

pub fn main(init: std.process.Init) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, "modestty\n");
}

test {
    switch (@import("builtin").os.tag) {
        .macos, .linux => _ = @import("Pty.zig"),
        else => return error.SkipZigTest,
    }
}
