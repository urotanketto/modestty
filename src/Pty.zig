//! A pseudoterminal pair owned by the executable.
const Pty = @This();

const std = @import("std");
const Io = std.Io;
const posix = std.posix;

master: Io.File,
slave: Io.File,

extern "c" fn openpty(
    master: *c_int,
    slave: *c_int,
    name: ?[*]u8,
    term: ?*const posix.termios,
    size: ?*const posix.winsize,
) c_int;

/// Open a terminal pair without changing the caller's terminal settings.
pub fn open(io: Io) !Pty {
    var master: c_int = undefined;
    var slave: c_int = undefined;
    if (openpty(&master, &slave, null, null, null) == -1) return error.OpenPtyFailed;

    const pty: Pty = .{
        .master = .{ .handle = master, .flags = .{ .nonblocking = false } },
        .slave = .{ .handle = slave, .flags = .{ .nonblocking = false } },
    };
    errdefer pty.close(io);
    for ([_]c_int{ master, slave }) |fd| {
        if (std.c.fcntl(fd, posix.F.SETFD, @as(c_int, posix.FD_CLOEXEC)) == -1)
            return error.SetCloseOnExecFailed;
    }
    return pty;
}

pub fn close(pty: Pty, io: Io) void {
    Io.File.closeMany(io, &.{ pty.slave, pty.master });
}

test "both ends are close-on-exec" {
    const io = std.testing.io;
    const pty = try open(io);
    defer pty.close(io);

    for ([_]Io.File{ pty.master, pty.slave }) |file| {
        const flags = std.c.fcntl(file.handle, posix.F.GETFD);
        try std.testing.expect(flags != -1 and flags & posix.FD_CLOEXEC != 0);
    }
}

test "input reaches the slave and ONLCR controls output newline translation" {
    const io = std.testing.io;
    const pty = try open(io);
    defer pty.close(io);

    // Set the line discipline on this test's PTY only.
    var tty = try posix.tcgetattr(pty.slave.handle);
    tty.lflag.ICANON = true;
    tty.lflag.ECHO = false;
    tty.lflag.ECHONL = false;
    tty.iflag.INLCR = false;
    tty.oflag.OPOST = true;
    tty.oflag.ONLCR = true;
    try posix.tcsetattr(pty.slave.handle, .NOW, tty);

    try pty.master.writeStreamingAll(io, "hi\n");
    try expectBytes(pty.slave, "hi\n");

    try pty.slave.writeStreamingAll(io, "OK\n");
    try expectBytes(pty.master, "OK\r\n");

    tty.oflag.ONLCR = false;
    try posix.tcsetattr(pty.slave.handle, .NOW, tty);
    try pty.slave.writeStreamingAll(io, "OK\n");
    try expectBytes(pty.master, "OK\n");
}

fn expectBytes(file: Io.File, comptime expected: []const u8) !void {
    var buf: [expected.len]u8 = undefined;
    var fds = [_]posix.pollfd{.{ .fd = file.handle, .events = posix.POLL.IN }};
    var n: usize = 0;
    while (n < buf.len) {
        if (try posix.poll(&fds, 1000) == 0) return error.PtyReadTimeout;
        if (fds[0].revents & posix.POLL.IN == 0) return error.PtyNotReadable;
        const len = try posix.read(file.handle, buf[n..]);
        if (len == 0) return error.EndOfStream;
        n += len;
    }
    try std.testing.expectEqualStrings(expected, &buf);
}
