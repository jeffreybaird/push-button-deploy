#![forbid(unsafe_code)]

#[cfg(all(not(target_os = "macos"), not(test)))]
compile_error!("Building the AppKit application requires macOS.");

fn display_name(package: &str) -> String {
    package
        .split(['-', '_'])
        .filter_map(|word| {
            let mut letters = word.chars();
            Some(format!(
                "{}{}",
                letters.next()?.to_ascii_uppercase(),
                letters.as_str()
            ))
        })
        .collect::<Vec<_>>()
        .join(" ")
}

#[cfg(target_os = "macos")]
fn main() {
    use objc2::{MainThreadMarker, rc::autoreleasepool};
    use objc2_app_kit::{NSAlert, NSApplication, NSApplicationActivationPolicy};
    use objc2_foundation::NSString;

    autoreleasepool(|_| {
        let main_thread = MainThreadMarker::new().expect("AppKit needs the main thread");
        let app = NSApplication::sharedApplication(main_thread);
        app.setActivationPolicy(NSApplicationActivationPolicy::Regular);
        app.finishLaunching();

        let title = display_name(env!("CARGO_PKG_NAME"));
        let details = format!(
            "Version {} · {}",
            env!("CARGO_PKG_VERSION"),
            std::env::consts::ARCH
        );
        let dialog = NSAlert::new(main_thread);
        dialog.setMessageText(&NSString::from_str(&title));
        dialog.setInformativeText(&NSString::from_str(&details));
        dialog.runModal();
    });
}

#[test]
fn formats_the_dialog_title_without_empty_words() {
    assert_eq!(display_name("desk-notes_v2"), "Desk Notes V2");
    assert_eq!(display_name("my__app"), "My App");
}
