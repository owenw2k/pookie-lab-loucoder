// Shows the picture above the prompt of a new chat, and nowhere else.
const plugin = require("@opencode/plugin");
const ui = require("@opencode/ui");
const { face } = require("./picture.json");

const SIZE = 128;

module.exports = plugin.defineWindow((ctx) => {
    ctx.AddSlot({
        id: "picture",
        at: "composer.before",
        render: (_view, { draft }) =>
            draft ? ui.row({ w: "full", justify: "center" }, [ui.image({ src: face, w: SIZE, h: SIZE, fit: "contain", label: "" })]) : null,
    });
});
