// Checks that the members the README attributes to this package's own types
// actually exist on them.
//
// Why this file exists: the Core APIs table had a row reading
// "`ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` | Base classes;
// implement `buildResponsive(context, size)`". Half true. `buildResponsive`
// is on `ResponsiveStatelessWidget` and on `ResponsiveState`, and
// `ResponsiveStatefulWidget` has nothing but a constructor — so a reader
// following that row wrote code that does not compile, and nothing caught it
// because no test read the README as a set of API claims.
//
// Where the member lists come from: `lib/**.dart`, parsed here. Generating
// dartdoc at test time would be accurate and far too slow for a unit suite,
// and a checked-in API index would go stale exactly when it matters. The
// parser below is deliberately small: it finds class / mixin / enum /
// extension declarations, walks each body at its top level, and records the
// name each member declaration introduces. It is not an analyzer and does
// not try to be.
//
// ---------------------------------------------------------------------------
// Scoping, which is the whole design problem
// ---------------------------------------------------------------------------
// The README names plenty of APIs that are not this package's to own, and a
// check that flags those is a check that gets deleted the first time it
// misfires. Four rules keep it quiet:
//
// 1. **Only names this package declares are checked.** A claimed member has
//    to be declared on *some* type in `lib/` before it is held against the
//    type the README attributes it to. That single rule disposes of every
//    Flutter SDK member the README mentions (`createState`, `MediaQuery
//    .sizeOf`, `Theme.of`, `setState`, …): the package never declares them,
//    so they are not in its vocabulary and are not this file's business.
//    `buildResponsive` *is* declared here, which is why defect 1 is in
//    scope.
// 2. **In the migration sections, three member names are skipped.** Not the
//    sections: just `of`, `maybeOf` and `when`. "Coming from 1.x" and the
//    "Migration Guide" name APIs that were deliberately removed, and those
//    three names are the entire overlap between "named there as removed" and
//    "still declared somewhere in this package" — measured by running those
//    sections with no exclusion at all, which fires five claims over exactly
//    those three names. Everything else in them stays checked, the
//    right-hand column of each table included, which is current API.
// 3. **A qualified claim is checked against its own receiver, not the row.**
//    `Responsive.value` inside a `ResponsiveGrid` row is a claim about
//    `Responsive`. Checking it against the row's subject is how a guard like
//    this drowns. Two lower-case receivers are mapped the same way,
//    `context` to `BuildContext` and `widget` to `Widget`, because they are
//    never instances of the row's subject — see `_receiverTypes`.
// 4. **An unqualified claim is checked against every type the row's first
//    cell names.** `| ... | implement `buildResponsive(...)` |` is a claim
//    about the row's subject and only makes sense there, so these are read
//    from table rows only. A row whose first cell names no type of this
//    package has no subject to check against, and its unqualified claims are
//    skipped rather than guessed at. A bare *type* name is never read as a
//    claim about the row's subject either: constructors are recorded under
//    their own class's name, so "pair it with `Spacing(16)`" in a `TwoPane`
//    row would otherwise fail on a correct sentence. Reproduced, then fixed.
//
// Rule 4 says *every*, and that is the rule defect 1 turns on. The shipped
// row listed two base classes and then said "implement `buildResponsive`",
// which was true of one of them. Resolving against *any* subject accepts
// that row — verified, it passed — so a row that names several types has to
// mean the member is on all of them. When only one of them has it, the
// README says which by qualifying the claim: `ResponsiveState
// .buildResponsive`, which rule 3 then checks against that type alone.
//
// What this leaves uncovered is worth stating twice over. Prose outside a
// table, and rows with an implicit subject, are only checked for qualified
// claims; the alternative is inventing a subject, and a wrong subject is a
// false positive. And the three names rule 2 skips are checked by nothing
// else: `migration_equivalence_test.dart` pins the 1.x -> 2.0 *semantics* by
// transcribing them into test code, and never reads the README, so the text
// of those tables can still drift. "Excluded here" does not mean "covered
// elsewhere".
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// ---------------------------------------------------------------- the source

/// A type declared in `lib/`, and the member names declared on it.
class _Declared {
  _Declared(this.name);

  final String name;
  final Set<String> members = <String>{};

  /// Supertypes named in the declaration header, package ones or not. Only
  /// the ones this package also declares can contribute members.
  final Set<String> supertypes = <String>{};

  /// Whether `lib/` declares this as a type of its own. False for the entry
  /// an `extension on Widget` creates: `Widget` is the SDK's, and only its
  /// extension members belong to this package.
  bool declaredHere = false;

  /// The file it was declared in, so the mention check below can tell the
  /// exported surface from the internals. `TextThemeSlot` is public in its
  /// own file and reachable from nowhere: `material_theme_resolver.dart` is
  /// imported by the text extensions, never exported, so the README has no
  /// reason to name it.
  String file = '';
}

/// Comments and the insides of string literals removed, so that no brace,
/// semicolon or keyword inside either is mistaken for code.
String _strip(String source) {
  final out = StringBuffer();
  var i = 0;
  while (i < source.length) {
    final rest = source.length - i;
    if (rest >= 2 && source[i] == '/' && source[i + 1] == '/') {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
      continue;
    }
    if (rest >= 2 && source[i] == '/' && source[i + 1] == '*') {
      i += 2;
      while (i + 1 < source.length &&
          !(source[i] == '*' && source[i + 1] == '/')) {
        i++;
      }
      i = i + 2 <= source.length ? i + 2 : source.length;
      continue;
    }
    if (source[i] == "'" || source[i] == '"') {
      final quote = source[i];
      final delim = source.startsWith(quote * 3, i) ? quote * 3 : quote;
      i += delim.length;
      while (i < source.length && !source.startsWith(delim, i)) {
        if (source[i] == r'\') i++;
        i++;
      }
      i = i + delim.length <= source.length ? i + delim.length : source.length;
      // An empty literal in its place keeps expressions looking like
      // expressions without carrying any of the old contents.
      out.write("''");
      continue;
    }
    out.write(source[i]);
    i++;
  }
  return out.toString();
}

/// The body that starts at the `{` at [open], without its braces.
String _body(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}') {
      depth--;
      if (depth == 0) return source.substring(open + 1, i);
    }
  }
  return source.substring(open + 1);
}

/// Every member-declaration header at the top level of a class body.
///
/// A header is the text up to whatever ends the declaration: `;` for a field
/// or an abstract member, `{` for a block body, `=>` for an expression one.
/// Nested bodies are skipped, so a call inside a method is never mistaken
/// for a declaration — over-collecting here would be the worse failure, since
/// it is absence that this file asserts on.
List<String> _headers(String body) {
  final headers = <String>[];
  final buffer = StringBuffer();
  var parens = 0;
  var i = 0;

  void flush() {
    final header = buffer.toString().trim();
    if (header.isNotEmpty) headers.add(header);
    buffer.clear();
  }

  /// Advances past a nested body or expression, keeping the nesting counts
  /// honest, and stops after [closer].
  void skipTo(String closer) {
    var braces = 0;
    while (i < body.length) {
      final c = body[i];
      if (c == '{' || c == '(' || c == '[') braces++;
      if (c == '}' || c == ')' || c == ']') braces--;
      i++;
      if (braces <= 0 && closer == '}' && c == '}') return;
      if (braces <= 0 && closer == ';' && c == ';') return;
    }
  }

  while (i < body.length) {
    final c = body[i];
    if (parens > 0) {
      if (c == '(') parens++;
      if (c == ')') parens--;
      buffer.write(c);
      i++;
      continue;
    }
    if (c == '(') {
      parens++;
      buffer.write(c);
      i++;
      continue;
    }
    if (c == ';') {
      flush();
      i++;
      continue;
    }
    if (c == '=' && i + 1 < body.length && body[i + 1] == '>') {
      flush();
      i += 2;
      skipTo(';');
      continue;
    }
    if (c == '{') {
      flush();
      skipTo('}');
      continue;
    }
    buffer.write(c);
    i++;
  }
  flush();
  return headers;
}

final _getter = RegExp(r'\bget\s+(\w+)');
final _setter = RegExp(r'\bset\s+(\w+)');
final _trailingName = RegExp(r'(\w+)\s*$');

/// The index of the `=` that makes this header a field with an initializer,
/// or of the `:` that opens a constructor's initializer list, or -1.
///
/// Only a top-level one counts: a default parameter value sits inside
/// brackets, and `==` / `=>` / `>=` / `<=` / `!=` are not assignments at
/// all. Everything from that point on is a value or an initializer list, not
/// part of the declaration being named.
int _initializer(String header) {
  var depth = 0;
  for (var i = 0; i < header.length; i++) {
    final c = header[i];
    if (c == '(' || c == '[' || c == '{' || c == '<') depth++;
    if (c == ')' || c == ']' || c == '}' || c == '>') depth--;
    if (depth > 0) continue;
    if (c == ':') return i;
    if (c != '=') continue;
    final before = i > 0 ? header[i - 1] : '';
    final after = i + 1 < header.length ? header[i + 1] : '';
    if (after == '=' || after == '>') continue;
    if (before == '=' || before == '>' || before == '<' || before == '!') {
      continue;
    }
    return i;
  }
  return -1;
}

/// The index of the `(` that opens this declaration's parameter list, or -1
/// if it has none.
///
/// Not simply the first `(`: in `final void Function()? onTap;` that one
/// belongs to the *type*, and taking it would name the member `Function`.
/// The parameter list is the one whose matching `)` is followed by nothing
/// but punctuation — no identifier can come after it, where a function type
/// is always followed by the name it types.
int _parameterList(String declaration) {
  for (var i = 0; i < declaration.length; i++) {
    if (declaration[i] != '(') continue;
    var depth = 0;
    var j = i;
    for (; j < declaration.length; j++) {
      if (declaration[j] == '(') depth++;
      if (declaration[j] == ')') {
        depth--;
        if (depth == 0) break;
      }
    }
    final tail = j + 1 < declaration.length ? declaration.substring(j + 1) : '';
    if (!RegExp(r'\w').hasMatch(tail)) return i;
  }
  return -1;
}

/// The member name a declaration header introduces, or null for the ones
/// this file does not track (operators, and anything unrecognised).
///
/// Implicit members are invisible to it by construction, since it only reads
/// what is written: `Object`'s `hashCode` / `toString` / `==` unless they are
/// overridden (`DesignTokens` overrides two, so those *are* seen), a
/// `StatefulWidget`'s inherited `key`, and anything an enum gets for free
/// beyond the three synthesised in [_scanPackage]. None of them is a claim
/// the README makes about this package, and rule 1 drops them anyway.
String? _nameOf(String header) {
  final getter = _getter.firstMatch(header);
  if (getter != null) return getter.group(1);
  final setter = _setter.firstMatch(header);
  if (setter != null) return setter.group(1);
  if (header.contains('operator')) return null;

  // `static const DesignTokens fallback = DesignTokens()` is `fallback`, not
  // `DesignTokens`: everything right of the `=` is the value, not the
  // declaration. A constructor's initializer list is cut the same way, which
  // leaves its own signature intact for the branch below.
  final assignment = _initializer(header);
  final declaration = assignment >= 0
      ? header.substring(0, assignment)
      : header;

  final paren = _parameterList(declaration);
  if (paren >= 0) {
    // `const ResponsiveGrid.extent(` -> `extent`, which is exactly how the
    // README names it. The unnamed constructor lands under the class's own
    // name, which is also how the README writes it: `ResponsiveScope({…})`.
    final before = declaration
        .substring(0, paren)
        .replaceAll(RegExp(r'<[^<>]*>'), '');
    return _trailingName.firstMatch(before)?.group(1);
  }
  return _trailingName.firstMatch(declaration.trim())?.group(1);
}

final _typeDeclaration = RegExp(r'\b(class|mixin|enum)\s+(\w+)([^{;]*)\{');
final _extensionDeclaration = RegExp(
  r'\bextension\s+(?:(\w+)\s*(?:<[^{]*?>)?\s+)?on\s+([^{]+)\{',
);
final _identifier = RegExp(r'[A-Za-z_]\w*');

/// The files `lib/flutter_dsl.dart` re-exports: the package's public surface.
Set<String> _exportedFiles() =>
    RegExp(r"export '([^']+)'")
        .allMatches(File('lib/flutter_dsl.dart').readAsStringSync())
        .map((m) => 'lib/${m.group(1)!}')
        .toSet();

/// Everything `lib/` declares: type name -> members, plus the extension
/// members folded onto the type they extend.
Map<String, _Declared> _scanPackage() {
  final declared = <String, _Declared>{};
  _Declared at(String name) =>
      declared.putIfAbsent(name, () => _Declared(name));

  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    final source = _strip(file.readAsStringSync());

    for (final match in _typeDeclaration.allMatches(source)) {
      final kind = match.group(1)!;
      final type = at(match.group(2)!)
        ..declaredHere = true
        ..file = file.path;
      // `extends A with B implements C` — bare identifiers, package or not.
      for (final name in _identifier.allMatches(match.group(3)!)) {
        final word = name.group(0)!;
        if (word == 'extends' || word == 'with' || word == 'implements') {
          continue;
        }
        type.supertypes.add(word);
      }

      if (kind == 'enum') {
        // What the language adds to every enum. Written nowhere, so the
        // parser cannot see them, and `WindowSize.values` is a perfectly
        // ordinary thing for the README to name.
        type.members.addAll(const <String>['values', 'index', 'name']);
      }

      final body = _body(source, match.end - 1);
      final headers = _headers(body);
      for (var h = 0; h < headers.length; h++) {
        if (kind == 'enum' && h == 0) {
          // The first chunk of an enum body is its values, comma separated.
          for (final value in headers[h].split(',')) {
            final name = _identifier.firstMatch(value.trim());
            if (name != null) type.members.add(name.group(0)!);
          }
          continue;
        }
        final name = _nameOf(headers[h]);
        if (name != null) type.members.add(name);
      }
    }

    for (final match in _extensionDeclaration.allMatches(source)) {
      // `on Iterable<Widget>` / `on WindowSize` / `on Widget?` — the receiver
      // without its generics or nullability.
      final receiver = _identifier.firstMatch(match.group(2)!)?.group(0);
      if (receiver == null) continue;
      final type = at(receiver);
      for (final header in _headers(_body(source, match.end - 1))) {
        final name = _nameOf(header);
        if (name != null) type.members.add(name);
      }
    }
  }
  return declared;
}

// ---------------------------------------------------------------- the README

/// One thing the README says about one type.
class _Claim {
  _Claim(this.member, this.types, this.where);

  /// The member the README attributes.
  final String member;

  /// The types it may belong to: one receiver for a qualified claim, the
  /// row's subjects for an unqualified one.
  final List<String> types;

  /// The README line, for the failure message.
  final String where;
}

final _inlineCode = RegExp(r'`([^`]+)`');
final _chain = RegExp(r'[A-Za-z_]\w*(?:\s*\.\s*[A-Za-z_]\w*)*');

/// Receivers the README writes in lower case that are not instances of the
/// row's subject at all.
///
/// `context.windowSize` is a claim about the extension on [BuildContext],
/// which the parser has already folded the `windowSize` / `windowWidth`
/// getters onto. Without this it is read as a claim about whatever type the
/// row happens to be about, which in the migration table meant attributing
/// two live members of `BuildContext` to `ResponsiveScope` — a false
/// positive on a correct sentence, and the reason the lower-case receiver
/// heuristic needs this map rather than trust.
const _receiverTypes = <String, String>{
  'context': 'BuildContext',
  'widget': 'Widget',
};

/// Reads claims out of one inline-code span.
///
/// [subjects] is empty outside a table row, which is what confines
/// unqualified claims to rows — see rule 4 at the top of this file.
List<_Claim> _claimsIn(
  String span,
  Set<String> knownTypes,
  List<String> subjects,
  String line,
) {
  final claims = <_Claim>[];
  for (final match in _chain.allMatches(span)) {
    final parts = match
        .group(0)!
        .split('.')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final leadingDot = match.start > 0 && span[match.start - 1] == '.';
    final after = match.end < span.length ? span[match.end] : '';
    final called = after == '(' || after == '<';

    if (parts.length >= 2 && knownTypes.contains(parts.first)) {
      claims.add(_Claim(parts[1], <String>[parts.first], line));
      continue;
    }
    final mapped = _receiverTypes[parts.first];
    if (parts.length >= 2 && mapped != null) {
      claims.add(_Claim(parts[1], <String>[mapped], line));
      continue;
    }
    if (subjects.isEmpty) continue;
    if (parts.length >= 2) {
      // `size.atLeast(...)`: a lower-case receiver with no mapping stands
      // for an instance of the row's subject.
      claims.add(_Claim(parts[1], subjects, line));
    } else if (knownTypes.contains(parts.first)) {
      // A bare type name, `Spacing(16)` or `ResponsiveScope({…})`. Not a
      // claim about the row's subject: constructors are recorded under their
      // class's own name, so every class name is in the vocabulary, and
      // attributing one to the row would fail on a sentence as ordinary as
      // "pair it with `Spacing(16)`" in the `TwoPane` row. Reproduced before
      // this branch existed.
      continue;
    } else if (called &&
        after == '<' &&
        parts.first[0].toUpperCase() == parts.first[0]) {
      // `State<YourWidget>` — a type application, never a member. The
      // same hazard as above for a type this package does not declare.
      continue;
    } else if (leadingDot || called) {
      // `.extent({…})` or `buildResponsive(context, size)`.
      claims.add(_Claim(parts.first, subjects, line));
    }
  }
  return claims;
}

/// The member names the migration sections name as *removed*, which this
/// package still declares somewhere else.
///
/// `ResponsiveScope.of` and `maybeOf` were removed in 2.0 and `of` / `maybeOf`
/// live on `DesignTokensScope`; `Responsive.when` was removed and `when` is a
/// current extension on `Widget`. Those three are the entire overlap between
/// "named in a migration table" and "in this package's vocabulary", measured
/// by running those sections with no exclusion at all. Excluding the three
/// names rather than the two whole sections keeps every other claim in them
/// checked — including the right-hand column, which is current API and had
/// been going unchecked.
const _removedButStillNamed = <String>{'of', 'maybeOf', 'when'};

List<_Claim> _readmeClaims(Set<String> knownTypes) {
  final claims = <_Claim>[];
  var inMigration = false;
  var inFence = false;

  for (final line in File('README.md').readAsLinesSync()) {
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    if (line.startsWith('## ')) {
      inMigration = line.contains('Coming from') || line.contains('Migration');
    }

    final spans = _inlineCode.allMatches(line).map((m) => m.group(1)!).toList();
    if (spans.isEmpty) continue;

    // A table row: `| subject | prose |`. The subject cell is where the row
    // says what it is about.
    final isRow = line.startsWith('|');
    final subjects = <String>[];
    if (isRow) {
      final firstCell = line.split('|').length > 1 ? line.split('|')[1] : '';
      for (final span in _inlineCode.allMatches(firstCell)) {
        for (final name in _identifier.allMatches(span.group(1)!)) {
          if (knownTypes.contains(name.group(0))) subjects.add(name.group(0)!);
        }
      }
    }

    for (final span in spans) {
      claims.addAll(
        _claimsIn(span, knownTypes, subjects, line).where(
          (c) => !inMigration || !_removedButStillNamed.contains(c.member),
        ),
      );
    }
  }
  return claims;
}

void main() {
  late final Map<String, _Declared> declared;
  late final Set<String> vocabulary;

  setUpAll(() {
    declared = _scanPackage();
    vocabulary = <String>{for (final type in declared.values) ...type.members};
  });

  /// Whether [type] has [member], following package supertypes.
  bool has(String type, String member, [Set<String>? seen]) {
    final visited = seen ?? <String>{};
    if (!visited.add(type)) return false;
    final decl = declared[type];
    if (decl == null) return false;
    if (decl.members.contains(member)) return true;
    return decl.supertypes.any((s) => has(s, member, visited));
  }

  test('the parser found the package it is supposed to be reading', () {
    // A silently empty scan would make every assertion below vacuous: no
    // claim can fail if nothing is in the vocabulary. These are spot checks
    // on shapes the parser has to get right — an abstract method, a static,
    // a named constructor, an extension member and an enum value.
    expect(declared, isNotEmpty);
    expect(has('ResponsiveStatelessWidget', 'buildResponsive'), isTrue);
    expect(has('ResponsiveState', 'buildResponsive'), isTrue);
    expect(has('Responsive', 'value'), isTrue);
    expect(has('ResponsiveGrid', 'extent'), isTrue);
    expect(has('WindowSize', 'atLeast'), isTrue, reason: 'via an extension');
    expect(has('WindowSize', 'extraLarge'), isTrue, reason: 'an enum value');
    expect(has('BuildContext', 'windowSize'), isTrue, reason: 'an extension');
    expect(has('DesignTokens', 'fallback'), isTrue, reason: 'a static field');
    // Function-typed fields, which is where this parser went wrong once:
    // `final Widget Function()? orElse;` has a `(` inside its *type*, and
    // taking the first one named the member `Function` and lost `orElse`.
    // Silent at the time — neither name was in the vocabulary — but
    // `void Function()? onTap` is an everyday shape, and a mis-parsed name
    // that collides with a real member elsewhere turns silence into a false
    // positive. Spot-checked here because the shape is invisible otherwise.
    expect(
      declared['WhenWidget']?.members,
      containsAll(<String>['value', 'cases', 'orElse']),
      reason: 'a function-typed field must be named after the field',
    );
    expect(
      declared['WhenWidget']?.members,
      isNot(contains('Function')),
      reason: 'and must not invent a member out of its type',
    );
    expect(
      has('ResponsiveStatefulWidget', 'buildResponsive'),
      isFalse,
      reason: 'the defect this file exists for must be visible to it',
    );
  });

  test('every public type this package declares is named in the README', () {
    // The cheaper net under the one above, and the one that catches the
    // opposite failure: a type documented *nowhere*. `DesignSystemEntry`
    // shipped in 2.1.0 like that, as the element type of
    // `DesignSystemCatalog.entries` and `byCategory` — so every reader
    // iterating the catalog met a type the README never mentioned.
    //
    // Mentioned, not documented: this cannot tell a table row from a passing
    // aside, and the whole README is in scope here, migration sections
    // included. It is a presence check, which is all it claims to be.
    final readme = File('README.md').readAsStringSync();
    final exported = _exportedFiles();
    final unmentioned =
        declared.values
            .where(
              (t) =>
                  t.declaredHere &&
                  !t.name.startsWith('_') &&
                  exported.contains(t.file),
            )
            .map((t) => t.name)
            .where((name) => !readme.contains(name))
            .toList()
          ..sort();
    expect(
      unmentioned,
      isEmpty,
      reason: 'public types the README never names anywhere',
    );
  });

  test('every member the README attributes to a type of this package exists', () {
    final wrong = <String>[];
    for (final claim in _readmeClaims(declared.keys.toSet())) {
      if (!vocabulary.contains(claim.member)) continue; // rule 1
      // Rule 4: every type named, not merely one of them.
      final missing = claim.types.where((t) => !has(t, claim.member)).toList();
      if (missing.isEmpty) continue;
      wrong.add(
        'README attributes `${claim.member}` to '
        '${missing.map((t) => '`$t`').join(' and ')}, which '
        '${missing.length == 1 ? 'does' : 'do'} not declare or inherit it.'
        '\n    Declared on: '
        '${declared.entries.where((e) => e.value.members.contains(claim.member)).map((e) => '`${e.key}`').join(', ')}'
        '\n    In: ${claim.where.trim()}',
      );
    }
    expect(
      wrong.toSet().toList()..sort(),
      isEmpty,
      reason:
          'Each entry below is a member the README says a type of this '
          'package has, where the source says otherwise. Fix the README, or '
          'the type. If the member really is on only one of the types a row '
          'names, say so by qualifying it: `TheType.theMember`.',
    );
  });
}
