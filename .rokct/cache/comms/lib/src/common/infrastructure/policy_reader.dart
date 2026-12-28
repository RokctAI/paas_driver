// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.


// The one read of a site's privacy policy (queue item 152). A site keeps its
// privacy text as its published Web Page with the route "policy"; this reads
// it with api.page.get_page and turns the page's HTML into Markdown, so every
// app can show the policy inside the app. Comms' SettingsRepository.getPolicy
// and the Sticks app's Privacy policy page (the hub's policy) both read here.
import 'package:base_sdk/src/handlers/network_exceptions.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';

/// A published policy: its title and its words as Markdown. Not named
/// PolicyPage: corporate_sdk's screen has that name, and an app's main.dart
/// imports both SDKs.
class PolicyText {
  final String title;
  final String text;
  const PolicyText(this.title, this.text);
}

typedef PolicyCall = Future<dynamic> Function(String cmd, Map<String, dynamic> payload);

class PolicyReader {
  static const cmd = 'api.page.get_page';
  static const route = 'policy';

  final PolicyCall _call;

  /// [call] asks a site a guest cmd; left out, it is this app's own site.
  /// The Sticks app passes its hub call, since its policy is the hub's.
  PolicyReader({PolicyCall? call}) : _call = call ?? _ownSite;

  static Future<dynamic> _ownSite(String cmd, Map<String, dynamic> payload) =>
      const PlatformGateway().call(cmd, payload: payload, requireAuth: false);

  /// The site's answer as it comes (the page, with its translation). Failures
  /// throw, as the call does.
  Future<dynamic> fetch() async {
    final out = await _call(cmd, {'route': route});
    return out is Map && out.containsKey('message') ? out['message'] : out;
  }

  /// The published policy, or null when the site has none published yet
  /// (it answers 404, or 403 for a draft). Other failures throw.
  Future<PolicyText?> load() async {
    dynamic out;
    try {
      out = await fetch();
    } catch (e) {
      final s = NetworkExceptions.getDioStatus(e);
      if (s == 404 || s == 403) return null;
      final said = '$e'.toLowerCase();
      if (said.contains('not found') || said.contains('not published') || said.contains('doesnotexist')) return null;
      rethrow;
    }
    final t = out is Map ? out['translation'] : null;
    if (t is! Map) return null;
    final text = markdownOf((t['description'] ?? '').toString());
    if (text.isEmpty) return null;
    return PolicyText((t['title'] ?? '').toString().trim(), text);
  }

  /// The page's HTML (a Text Editor field) as Markdown an app can show:
  /// headings, paragraphs, lists, bold, italics and links; other tags go.
  static String markdownOf(String html) {
    var s = html.replaceAll('\r', '');
    s = s.replaceAllMapped(RegExp(r'<h([1-6])[^>]*>(.*?)</h\1>', caseSensitive: false, dotAll: true),
        (m) => '\n\n${'#' * (int.parse(m[1]!) < 3 ? 2 : 3)} ${_inline(m[2]!)}\n\n');
    s = s.replaceAllMapped(RegExp(r'<li[^>]*>(.*?)</li>', caseSensitive: false, dotAll: true), (m) => '\n- ${_inline(m[1]!)}');
    s = s.replaceAll(RegExp(r'</?(ul|ol)[^>]*>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
    s = s.replaceAll(RegExp(r'</(p|div)>', caseSensitive: false), '\n\n');
    s = _inline(s);
    s = s.split('\n').map((l) => l.trimRight()).join('\n');
    return s.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static String _inline(String s) {
    s = s.replaceAllMapped(RegExp(r'<(strong|b)>(.*?)</\1>', caseSensitive: false, dotAll: true), (m) => '**${m[2]}**');
    s = s.replaceAllMapped(RegExp(r'<(em|i)>(.*?)</\1>', caseSensitive: false, dotAll: true), (m) => '*${m[2]}*');
    s = s.replaceAllMapped(RegExp(r'''<a[^>]*href=["'](https?://[^"']+|mailto:[^"']+)["'][^>]*>(.*?)</a>''', caseSensitive: false, dotAll: true),
        (m) => '[${m[2]}](${m[1]})');
    s = s.replaceAll(RegExp(r'<[^>]+>'), '');
    return s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
  }
}
