import 'package:url_launcher/url_launcher.dart';

import 'widgets/install_card.dart';

/// Rechtliche Seiten liegen neben dem Spiel im Web (web/datenschutz.html, web/konto-loeschen.html).
Uri privacyPolicyUrl(String lang) => Uri.parse('${gameUrl}datenschutz.html${lang == 'en' ? '#en' : ''}');

Future<void> openPrivacyPolicy(String lang) => launchUrl(privacyPolicyUrl(lang), mode: LaunchMode.externalApplication);
