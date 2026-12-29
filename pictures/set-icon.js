// Gives an app an icon, as: osascript -l JavaScript set-icon.js <picture> <app>
ObjC.import("AppKit");
function run([icon, app]) {
  const image = $.NSImage.alloc.initWithContentsOfFile(icon);
  // Without a picture macOS would take the icon away and call that a success.
  if (image.isNil()) throw new Error("cannot read " + icon);
  if (!$.NSWorkspace.sharedWorkspace.setIconForFileOptions(image, app, 0)) throw new Error("macOS refused it");
}
