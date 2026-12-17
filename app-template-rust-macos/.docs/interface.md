# Native interface and interaction design

## Keep the first screen honest

The starter's `NSAlert` is a launch demonstration. Its title is the readable
package name. A second line shows the version and target architecture.
Dismissing it ends the program. Keep OK while acknowledgement is the only
action. When the app gains a primary task, give that task a window and
move version information to About. Avoid a startup confirmation users must
dismiss on every launch.

Before changing a screen, write down the action someone came to perform,
the evidence that it succeeded and the way back if it failed. Choose native
AppKit controls with familiar labels and keyboard behavior. Use safe typed
bindings for any new controls. Custom drawing adds work for focus, text
scaling, input methods and accessibility.

## Design the whole interaction

Consider adding an export operation to a future document window.

| State | What the user sees and can do |
| --- | --- |
| No document | Explain how to open one. Disable Export. |
| Ready | Offer Export… because a destination is still needed. |
| Choosing a destination | Cancel returns to the unchanged document. |
| Writing | Show progress, prevent duplicate submission and leave unrelated actions available. |
| Saved | Identify the result and offer to reveal it when useful. |
| Write failed | Preserve edits and offer a different destination or a retry. |

Use the same availability rule for a menu item, toolbar button and keyboard
shortcut. Recheck that rule when the action runs. If edits continued during
export, identify which revision was written. Exporting a copy shouldn't
clear unsaved edits in the original document.

Reserve interruptions for decisions that need immediate attention. For a
conflict, name the affected item and explain what Replace would overwrite.
Offer Cancel and a way to keep both versions when supported. Keep destructive
choices out of the default Return action. A routine success can appear in
the window without interrupting the next task.

## Review the layout on a Mac

Use system fonts, semantic colors and layouts that accommodate longer
translations. Format complete messages so translators can reorder values.
Try a long filename, right-to-left text, narrow windows and both appearances.
Make sure truncation preserves enough information to distinguish two similar
destinations. Exercise shortcuts while editing text, cancel a sheet and
check which control receives the next keystroke.

Consult Apple's [alert design guidance](https://developer.apple.com/design/human-interface-guidelines/alerts)
and the [accessibility review](accessibility.md).
