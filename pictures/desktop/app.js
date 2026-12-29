// Gives the app the picture as its icon at each start, since an update of the app
// brings its own back.
const plugin = require("@opencode/plugin");
const { icon } = require("./picture.json");

module.exports = plugin.defineApp(async (ctx) => {
    const set = await ctx.GetService("Process").RunAsync({
        program: "/usr/bin/osascript",
        args: ["-l", "JavaScript", ...icon],
        timeout: 30,
    });
    if (!set.ok) ctx.GetService("Console").Error("could not set the app's icon", set.error || set.stderr);
});
