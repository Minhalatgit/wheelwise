import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// The user's round photo: [bytes] (a photo picked but not saved yet), else
/// [imageUrl], else the initials of [name], else a person icon.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.bytes,
    this.radius = 28,
  });

  final String name;
  final String? imageUrl;
  final Uint8List? bytes;
  final double radius;

  /// Up to two letters: the first letters of the first and last words.
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '';
    final first = words.first;
    final last = words.length > 1 ? words.last : null;
    String initial(String word) => String.fromCharCodes([word.runes.first]);
    return [
      initial(first),
      if (last != null) initial(last),
    ].join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = radius * 2;
    final initials = initialsOf(name);

    final fallback = ColoredBox(
      color: scheme.secondaryContainer,
      child: Center(
        child: initials.isEmpty
            ? Icon(
                Icons.person_rounded,
                size: radius,
                color: scheme.onSecondaryContainer,
              )
            : Text(
                initials,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  // Scales with the avatar: 20 at the Profile size, 30 on
                  // Edit profile.
                  fontSize: radius * 0.7,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSecondaryContainer,
                ),
              ),
      ),
    );

    final memory = bytes;
    final url = imageUrl;
    final Widget content;
    if (memory != null) {
      content = Image.memory(
        memory,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else if (url != null) {
      content = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      content = fallback;
    }

    return Semantics(
      label: context.l10n.profileAvatarLabel,
      image: true,
      excludeSemantics: true,
      child: ClipOval(
        child: SizedBox.square(dimension: size, child: content),
      ),
    );
  }
}
