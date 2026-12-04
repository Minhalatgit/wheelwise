# UI polish: decisions

## Needs your review

1. **"Tapping on keyboard should also close the keyboard on any form"** was read as: the keyboard's action button moves to the next typed field, and closes the keyboard on the last or only one. Please confirm this is what you meant.
2. **Support message** (multiline) keeps the Enter key for new lines. It closes by tapping outside or dragging. Making Enter close it would remove line breaks.
3. **iOS number and phone keyboards have no action button.** They close by tapping outside or dragging. No "Done" bar was added above the keyboard.
4. **"Next" skips controls that aren't typed** (chips, checkbox, date, read-only email). For example, in Add expense it goes from Amount straight to Odometer, past Category and Date. Save still validates the category.

## Decisions

- **Tap outside:** one `DismissKeyboard` wraps the app. A tap on empty space or plain text closes the keyboard. A tap on a button, chip or checkbox does only that control's job and leaves the keyboard open.
- **Drag to close** was added to the four auth screens, which lacked it (other forms already had it).
- **"Next" and the password eye:** the show/hide button is no longer a keyboard focus stop.
- **Terms on Create account:** a compact checkbox, with the whole row (48 px high) toggling it. The links sit directly under the label, aligned with it, and keep 48 px tap areas with their text at the top.
- **Code field:** built on `pinput` 7.0.0 (approved 2026-12-05, listed in `docs/PLAN.md` section 5; it replaces the in-house boxes), coloured from the app theme. Auto-submit, paste (long-press), one-time-code autofill, backspace and the error state are kept. The visible "6-digit code" label is gone but is still read by screen readers. Pinput's default of closing the keyboard on the sixth digit is turned off, so a rejected code can be corrected right away. SMS retrieval is not set up: the codes arrive by email.
- Phone handling on sign-up was not touched.

## Not verified on a device

- Keyboard behaviour on real iOS and Android keyboards (action buttons, tap outside, drag).
- One-time-code autofill, and the paste menu and selection handles over the code boxes.
- How the terms rows and code boxes look in light and dark, on small screens and with large text. Widget tests cover both themes, but nothing was checked by eye.
