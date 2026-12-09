const std = @import("std");
pub const root = "https://github.com/elihu3tz";
pub const map_commit = "1e2686f581c5d876d39e9aa5fc6f202cc3ae2ee8";
pub const Status = enum(u8) { F = 0x46, T = 0x54, U = 0x55 };
pub const repos = [_][]const u8{
    "elihu3tz/ring_of_alefbet",
    "elihu3tz/ring-of-ma",
    "elihu3tz/hub.gitlib",
    "elihu3tz/foldo1",
    "elihu3tz/hash-core",
    "elihu3tz/hybrid-frame",
    "elihu3tz/HashCli",
    "elihu3tz/ring-map",
    "elihu3tz/ring-of-alefbet-architecture",
    "elihu3tz/ring-of-alefbet-certificates",
    "elihu3tz/kitmember",
    "elihu3tz/runi-reminders",
    "elihu3tz/Lean",
    "elihu3tz/pastel-greenhouse-vista",
    "elihu3tz/blueberry-layout-lover",
    "anthropics/claude-code",
    "huggingface/smolagents",
    "leanprover/lean4",
    "leanprover-community/mathlib4",
    "google-deepmind/formal-conjectures",
    "leanprover-community/riemann-hypothesis",
};
pub const mapped = [_]usize{ 0, 1, 2, 3, 4 };
pub const initial = [_]Status{.U} ** repos.len;
pub fn main() void {
    std.debug.print("ROOT={s}\n", .{root});
    for (repos, initial, 0..) |repo, status, i| {
        std.debug.print("{d:0>2} {c} {s}\n", .{ i + 1, @intFromEnum(status), repo });
    }
}
test "registry cardinality" {
    try std.testing.expectEqual(@as(usize, 21), repos.len);
    try std.testing.expectEqual(@as(usize, 5), mapped.len);
}
