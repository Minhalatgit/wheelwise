import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// Builds the localized sentence, given the stand-ins for the two links.
typedef TermsSentenceBuilder = String Function(String terms, String privacy);

/// A localized sentence in which the Terms and Privacy Policy links are bold
/// and tappable, e.g. "I agree to the **Terms** and **Privacy Policy**".
class TermsLinkedText extends StatefulWidget {
  const TermsLinkedText({
    super.key,
    required this.sentence,
    required this.onTermsTap,
    required this.onPrivacyTap,
    required this.style,
    this.linkColor,
    this.textAlign = TextAlign.start,
  });

  /// Called with marker strings that must appear once in the sentence.
  final TermsSentenceBuilder sentence;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;
  final TextStyle? style;

  /// Colour of the bold links; defaults to the text colour.
  final Color? linkColor;
  final TextAlign textAlign;

  @override
  State<TermsLinkedText> createState() => _TermsLinkedTextState();
}

class _TermsLinkedTextState extends State<TermsLinkedText> {
  // Private-use characters stand in for the links while the localized
  // sentence is split, so translations can place them anywhere.
  static const _termsMarker = '';
  static const _privacyMarker = '';

  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => widget.onTermsTap();
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => widget.onPrivacyTap();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final linkStyle = widget.style?.copyWith(
      color: widget.linkColor,
      fontWeight: FontWeight.w700,
    );

    final sentence = widget.sentence(_termsMarker, _privacyMarker);
    final spans = <InlineSpan>[
      for (final part in sentence.split(RegExp('(?=[])|(?<=[])')))
        switch (part) {
          _termsMarker => TextSpan(
            text: l10n.authTermsLink,
            style: linkStyle,
            recognizer: _terms,
          ),
          _privacyMarker => TextSpan(
            text: l10n.authPrivacyLink,
            style: linkStyle,
            recognizer: _privacy,
          ),
          _ => TextSpan(text: part),
        },
    ];

    return Text.rich(
      TextSpan(children: spans),
      textAlign: widget.textAlign,
      style: widget.style,
    );
  }
}
