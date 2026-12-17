# Accessibility review for macOS

Start with the task and the way someone knows it is complete. For the
starter, a person needs to hear or read the application name, version and
architecture and dismiss the alert. Run the built bundle in a logged-in
Mac session. A passing Rust test for the title covers the string alone.

## Check the starter

1. Launch with VoiceOver enabled. Listen for the dialog context, title,
   detail text and OK button. Check that the details are reachable even if
   VoiceOver doesn't announce them automatically.
2. Inspect the alert with Accessibility Inspector. Verify the button role,
   accessible name and available action. Compare the exposed version with
   the text on screen.
3. Activate OK with the keyboard. Relaunch and try the default action with
   Return. Verify the application exits each time. There is no document
   window to restore focus to in this example.

Record the macOS version, keyboard navigation settings and the sequence that
reproduces any failure. Use synthetic filenames and text in screenshots.

## Extending the UI

Prefer built-in AppKit controls. Check the accessibility tree before adding
custom labels. Repeating the control type in a label can cause VoiceOver to
say it twice. Give icon buttons names that describe actions, such as “Show
sidebar”. Expose whether the sidebar is visible. Hide purely decorative
duplicates from navigation while preserving meaningful groups and headings.

For a new edit form, associate each field with a visible label. If submission
fails, keep entered values, expose the reason next to the affected field
and move focus to a useful correction point. Announce important asynchronous
changes once. Avoid announcing every progress tick or moving focus when
background work finishes.

## Repeat for every changed state

- Enable keyboard navigation and traverse forward and backward. Check menus,
  sheets and dismissal without a pointer. On cancellation, return focus to
  the invoking control or a logical successor if that control disappeared.
- Try Increase Contrast, Differentiate Without Color and Reduce Motion.
  Combine color with text or shape and make the final state understandable
  without watching an animation.
- Test long translations and enlarged text where supported. Check focus
  rings for clipping and labels for unintended overlap.
- Add regression cases for label selection, action availability and error
  transitions. Repeat the failing interaction with assistive technology.

Use Apple's [Accessibility Inspector](https://developer.apple.com/documentation/accessibility/accessibility-inspector)
to investigate findings and its [accessibility guidelines](https://developer.apple.com/design/human-interface-guidelines/accessibility)
to review design decisions.
