/// How a paint's name is shown next to its code.
///
/// Citadel pots carry no number: their code is their name ("Nuln Oil"), so
/// "Nuln Oil Nuln Oil" would repeat it. Every screen goes through
/// [paintNameAfterCode] so the name is shown only once.
library;

/// Whether [name] only repeats [code] (case and spaces ignored: a swatch
/// code is typed in capitals, "NULN OIL").
bool nameRepeatsCode(String code, String name) =>
    _key(code) == _key(name) && _key(name).isNotEmpty;

/// The name to show after [code]: empty when the code already is the name.
String paintNameAfterCode(String code, String name) =>
    nameRepeatsCode(code, name) ? '' : name;

/// [parts] joined with [separator], empty ones left out: "Citadel Nuln Oil"
/// rather than "Citadel Nuln Oil " when the name is not shown.
String joinShown(Iterable<String> parts, [String separator = ' ']) =>
    parts.where((p) => p.isNotEmpty).join(separator);

String _key(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
