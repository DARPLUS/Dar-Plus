import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:cloud_functions/cloud_functions.dart';

class EmailSendResult {
  final bool sent;
  final String? error;

  const EmailSendResult({required this.sent, this.error});
}

/// Service d'envoi d'emails via EmailJS REST API.
///
/// EmailJS autorise les appels CORS depuis Flutter Web — aucun proxy nécessaire.
/// Le template HTML complet est généré côté Dart et envoyé comme variable.
///
/// ─── CONFIGURATION ────────────────────────────────────────────────────────
/// Les clés sont lues depuis le fichier .env (voir .env.example à la racine).
/// ─────────────────────────────────────────────────────────────────────────
class EmailService {
  static String get _serviceId =>
      (dotenv.env['EMAILJS_SERVICE_ID'] ?? '').trim();
  static String get _templateId =>
      (dotenv.env['EMAILJS_TEMPLATE_ID'] ?? '').trim();
  static String get _publicKey =>
      (dotenv.env['EMAILJS_PUBLIC_KEY'] ?? '').trim();
  static String get _appUrl {
    final configured = (dotenv.env['APP_URL'] ?? '').trim();
    if (configured.isNotEmpty) return configured.replaceFirst(RegExp(r'/+$'), '');
    final current = Uri.base;
    if (current.hasAuthority &&
        current.host.isNotEmpty &&
        current.host != 'localhost' &&
        current.host != '127.0.0.1') {
      return current.origin;
    }
    return 'https://darplus-edfbe.web.app';
  }

  static String _escapeHtml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  static Future<EmailSendResult> sendFirebaseAuthEmail({
    required String type,
    required String toEmail,
    required String userName,
    String languageCode = 'fr',
  }) async {
    final missingSettings = <String>[
      if (_serviceId.isEmpty) 'EMAILJS_SERVICE_ID',
      if (_templateId.isEmpty) 'EMAILJS_TEMPLATE_ID',
      if (_publicKey.isEmpty) 'EMAILJS_PUBLIC_KEY',
    ];
    if (missingSettings.isNotEmpty) {
      return EmailSendResult(
        sent: false,
        error: 'Configuration manquante : ${missingSettings.join(', ')}',
      );
    }

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('sendFirebaseAuthEmail')
          .call<Map<String, dynamic>>({
            'type': type,
            'email': toEmail.trim().toLowerCase(),
            'userName': userName.trim(),
            'languageCode': languageCode,
            'emailJs': {
              'serviceId': _serviceId,
              'templateId': _templateId,
              'publicKey': _publicKey,
            },
          });
      if (result.data['sent'] == true) {
        return const EmailSendResult(sent: true);
      }
      return const EmailSendResult(
        sent: false,
        error: 'L’envoi EmailJS n’a pas été confirmé.',
      );
    } on FirebaseFunctionsException catch (error) {
      return EmailSendResult(
        sent: false,
        error: error.message ?? 'La fonction d’envoi EmailJS est indisponible.',
      );
    } catch (error) {
      return EmailSendResult(
        sent: false,
        error: 'Impossible d’envoyer cet e-mail via EmailJS : $error',
      );
    }
  }

  /// Envoie un email de bienvenue à un nouvel administrateur.
  /// Le beau template HTML est entièrement généré ici, dans le code Dart.
  static Future<EmailSendResult> sendNewAdminCredentials({
    required String toEmail,
    required String adminName,
    required String generatedPassword,
  }) async {
    final missingSettings = <String>[
      if (_serviceId.isEmpty) 'EMAILJS_SERVICE_ID',
      if (_templateId.isEmpty) 'EMAILJS_TEMPLATE_ID',
      if (_publicKey.isEmpty) 'EMAILJS_PUBLIC_KEY',
    ];
    if (missingSettings.isNotEmpty) {
      return EmailSendResult(
        sent: false,
        error: 'Configuration manquante : ${missingSettings.join(', ')}',
      );
    }

    final htmlBody = _buildAdminWelcomeHtml(
      adminName: _escapeHtml(adminName),
      toEmail: _escapeHtml(toEmail),
      generatedPassword: _escapeHtml(generatedPassword),
      appUrl: _escapeHtml(_appUrl),
    );

    try {
      final response = await http
          .post(
            Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': _serviceId,
              'template_id': _templateId,
              'user_id': _publicKey,
              'template_params': {
                'to_email': toEmail,
                'to_name': adminName,
                'from_name': 'DAR PLUS',
                'name': 'DAR PLUS',
                'subject': 'Vos accès Administrateur DAR PLUS',
                'html_body': htmlBody, // Le HTML complet passe ici
              },
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        debugPrint('Email envoyé avec succès à $toEmail via EmailJS !');
        return const EmailSendResult(sent: true);
      }
      final error =
          'EmailJS (${response.statusCode}) : ${response.body.trim().isEmpty ? 'réponse vide' : response.body.trim()}';
      debugPrint('$error');
      return EmailSendResult(sent: false, error: error);
    } catch (e) {
      debugPrint('Erreur réseau EmailJS: $e');
      return EmailSendResult(sent: false, error: 'Erreur réseau EmailJS : $e');
    }
  }

  /// Envoie un email de réinitialisation avec le vrai lien cliquable via EmailJS
  static Future<bool> sendPasswordResetWithLink({
    required String toEmail,
    required String userName,
    required String resetLink,
  }) async {
    if (_serviceId.isEmpty || _templateId.isEmpty || _publicKey.isEmpty) {
      debugPrint('EmailJS n’est pas configuré pour la réinitialisation.');
      return false;
    }
    final htmlBody = _buildPasswordResetWithLinkHtml(
      userName: userName,
      toEmail: toEmail,
      resetLink: resetLink,
    );
    try {
      final response = await _sendTemplate(
        toEmail: toEmail,
        userName: userName,
        subject: 'Réinitialisation de votre mot de passe DAR PLUS',
        htmlBody: htmlBody,
      );
      if (response.statusCode == 200) {
        debugPrint('Email reset avec lien envoyé à $toEmail');
        return true;
      }
      debugPrint('EmailJS erreur ${response.statusCode}: ${response.body}');
      return false;
    } catch (e) {
      debugPrint('Erreur EmailJS: $e');
      return false;
    }
  }

  static Future<bool> sendEmailVerificationWithLink({
    required String toEmail,
    required String userName,
    required String verificationLink,
  }) async {
    if (_serviceId.isEmpty || _templateId.isEmpty || _publicKey.isEmpty) {
      debugPrint('EmailJS n’est pas configuré pour la vérification.');
      return false;
    }
    final safeName = const HtmlEscape().convert(userName);
    final safeEmail = const HtmlEscape().convert(toEmail);
    final safeLink = const HtmlEscape().convert(verificationLink);
    final htmlBody = '''<!doctype html>
<html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<style>body{margin:0;background:#f4f4f4;font-family:Arial,sans-serif;color:#334155}.card{max-width:560px;margin:32px auto;background:white;border-radius:16px;overflow:hidden}.header{background:#0D544E;color:white;padding:28px;text-align:center;font-size:24px;font-weight:bold}.body{padding:32px;line-height:1.6}.button{display:inline-block;background:#0D544E;color:#fff!important;text-decoration:none;padding:14px 28px;border-radius:8px;font-weight:bold}.fallback{font-size:12px;word-break:break-all;color:#64748b}</style></head>
<body><div class="card"><div class="header">DAR PLUS</div><div class="body"><p>Bonjour $safeName,</p><p>Confirmez votre adresse e-mail <strong>$safeEmail</strong> pour activer votre compte client.</p><p style="text-align:center;margin:28px 0"><a class="button" href="$safeLink">Vérifier mon adresse e-mail</a></p><p>Si le bouton ne fonctionne pas, ouvrez ce lien :</p><p class="fallback"><a href="$safeLink">$safeLink</a></p><p>Si vous n’avez pas créé ce compte, ignorez cet e-mail.</p></div></div></body></html>''';
    try {
      final response = await _sendTemplate(
        toEmail: toEmail,
        userName: userName,
        subject: 'Vérifiez votre adresse e-mail DAR PLUS',
        htmlBody: htmlBody,
      );
      if (response.statusCode == 200) return true;
      debugPrint(
        'EmailJS vérification (${response.statusCode}): ${response.body}',
      );
      return false;
    } catch (e) {
      debugPrint('Erreur EmailJS vérification: $e');
      return false;
    }
  }

  static Future<http.Response> _sendTemplate({
    required String toEmail,
    required String userName,
    required String subject,
    required String htmlBody,
  }) => http
      .post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': userName,
            'from_name': 'DAR PLUS',
            'name': 'DAR PLUS',
            'subject': subject,
            'html_body': htmlBody,
          },
        }),
      )
      .timeout(const Duration(seconds: 20));

  /// Template HTML avec vrai bouton lien de réinitialisation
  static String _buildPasswordResetWithLinkHtml({
    required String userName,
    required String toEmail,
    required String resetLink,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1.0">
<style>
  body{margin:0;padding:0;background:#f4f4f4;font-family:'Segoe UI',Arial,sans-serif;}
  .wrapper{max-width:580px;margin:32px auto;background:#fff;border-radius:16px;overflow:hidden;box-shadow:0 4px 24px rgba(0,0,0,0.08);}
  .header{background:linear-gradient(135deg,#0D544E 0%,#0a3f3a 100%);padding:36px 32px 28px;text-align:center;}
  .header h1{color:#fff;font-size:28px;margin:0;letter-spacing:3px;font-weight:900;}
  .header p{color:rgba(255,255,255,0.75);font-size:13px;margin:6px 0 0;}
  .body{padding:36px 32px;}
  .greeting{font-size:17px;font-weight:700;color:#0F172A;margin-bottom:12px;}
  .text{font-size:14.5px;color:#475569;line-height:1.6;margin-bottom:20px;}
  .btn-wrap{text-align:center;margin:32px 0;}
  .btn{display:inline-block;background:#0D544E;color:#fff!important;text-decoration:none;padding:16px 40px;border-radius:50px;font-size:16px;font-weight:700;letter-spacing:0.5px;}
  .alert{background:#FEF3C7;border:1px solid #FDE68A;border-radius:10px;padding:12px 16px;font-size:12.5px;color:#92400E;margin:20px 0;}
  .link-fallback{font-size:11.5px;color:#94A3B8;word-break:break-all;margin-top:12px;}
  .footer{background:#F8FAFC;padding:18px 32px;text-align:center;font-size:11px;color:#94A3B8;border-top:1px solid #E2E8F0;}
</style>
</head>
<body>
<div class="wrapper">
  <div class="header">
    <h1>DAR PLUS</h1>
    <p>Des professionnels à votre service</p>
  </div>
  <div class="body">
    <p class="greeting">Bonjour $userName,</p>
    <p class="text">
      Nous avons reçu une demande de réinitialisation du mot de passe pour votre compte DAR PLUS associé à l'adresse <strong>$toEmail</strong>.
    </p>
    <p class="text">Cliquez sur le bouton ci-dessous pour choisir un nouveau mot de passe :</p>
    <div class="btn-wrap">
      <a href="$resetLink" class="btn">Réinitialiser mon mot de passe</a>
    </div>
    <div class="alert">
      Si vous n'avez pas demandé cette réinitialisation, ignorez cet email. Votre mot de passe reste inchangé.
    </div>
    <p class="link-fallback">
      Si le bouton ne fonctionne pas, copiez ce lien dans votre navigateur :<br>
      <a href="$resetLink" style="color:#0D544E;">$resetLink</a>
    </p>
    <p style="font-size:12px;color:#94A3B8;margin-top:8px;">⏱ Ce lien expire dans <strong>1 heure</strong>.</p>
  </div>
  <div class="footer">
    &copy; $year DAR PLUS — Tous droits réservés<br>
    <span style="color:#CBD5E1;">Cet email est automatique, merci de ne pas y répondre.</span>
  </div>
</div>
</body>
</html>''';
  }

  /// Envoie un email stylisé via EmailJS notifiant l'utilisateur
  /// qu'un lien de réinitialisation de mot de passe lui a été envoyé par Firebase.
  /// Le vrai lien cliquable est dans l'email Firebase envoyé séparément.
  static Future<bool> sendPasswordResetLinkNotification({
    required String toEmail,
    required String userName,
  }) async {
    final htmlBody = _buildPasswordResetLinkHtml(
      userName: userName,
      toEmail: toEmail,
    );

    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': userName,
            'from_name': 'DAR PLUS',
            'name': 'DAR PLUS',
            'subject': 'Réinitialisation de votre mot de passe DAR PLUS',
            'html_body': htmlBody,
          },
        }),
      );
      if (response.statusCode == 200) {
        debugPrint('Email notification reset envoyé à $toEmail');
        return true;
      } else {
        debugPrint('EmailJS erreur ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Erreur réseau EmailJS: $e');
      return false;
    }
  }

  /// Envoie un email de réinitialisation de mot de passe avec un mot de passe temporaire
  static Future<bool> sendPasswordResetEmail({
    required String toEmail,
    required String userName,
    required String temporaryPassword,
  }) async {
    final htmlBody = _buildPasswordResetHtml(
      userName: userName,
      toEmail: toEmail,
      temporaryPassword: temporaryPassword,
    );

    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': userName,
            'from_name': 'DAR PLUS',
            'name': 'DAR PLUS',
            'subject': 'Réinitialisation de votre mot de passe DAR PLUS',
            'html_body': htmlBody,
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint(
          'Email de réinitialisation envoyé avec succès à $toEmail via EmailJS !',
        );
        return true;
      } else {
        debugPrint('EmailJS erreur ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Erreur réseau EmailJS: $e');
      return false;
    }
  }

  /// Envoie un email d'acceptation de compte professionnel
  static Future<bool> sendProApprovedEmail({
    required String toEmail,
    required String proName,
    required String serviceType,
  }) async {
    final htmlBody = _buildProApprovedHtml(
      proName: proName,
      serviceType: serviceType,
    );

    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': proName,
            'from_name': 'DAR PLUS',
            'name': 'DAR PLUS',
            'subject': 'Félicitations ! Votre compte professionnel DAR PLUS est validé',
            'html_body': htmlBody,
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint(
          'Email d\'acceptation envoyé avec succès à $toEmail via EmailJS !',
        );
        return true;
      } else {
        debugPrint('EmailJS erreur ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Erreur réseau EmailJS: $e');
      return false;
    }
  }

  /// Envoie un email de refus de candidature avec le motif rédigé par l'administrateur
  static Future<bool> sendProRejectedEmail({
    required String toEmail,
    required String proName,
    required String reason,
  }) async {
    final htmlBody = _buildProRejectedHtml(proName: proName, reason: reason);

    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': proName,
            'from_name': 'DAR PLUS',
            'name': 'DAR PLUS',
            'subject': 'Mise à jour concernant votre candidature DAR PLUS',
            'html_body': htmlBody,
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint(
          'Email de refus envoyé avec succès à $toEmail via EmailJS !',
        );
        return true;
      } else {
        debugPrint('EmailJS erreur ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Erreur réseau EmailJS: $e');
      return false;
    }
  }

  /// Template HTML complet pour l'invitation d'un administrateur DAR PLUS.
  static String _buildAdminWelcomeHtml({
    required String adminName,
    required String toEmail,
    required String generatedPassword,
    required String appUrl,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; margin: 0; padding: 24px; }
    .card { max-width: 540px; margin: 0 auto; background: #ffffff; border-radius: 18px; padding: 32px; border: 1px solid #e2e8f0; box-shadow: 0 4px 12px rgba(0,0,0,0.05); }
    .badge { display: inline-block; background-color: #0D544E; color: #ffffff; padding: 6px 14px; border-radius: 20px; font-weight: bold; font-size: 13px; margin-bottom: 16px; }
    h2 { color: #0F172A; margin-top: 0; font-size: 22px; }
    p { color: #475569; font-size: 14.5px; line-height: 1.6; }
    .credentials { background-color: #f1f5f9; border-radius: 14px; padding: 20px; margin: 24px 0; border: 1px solid #cbd5e1; }
    .cred-line { display: flex; justify-content: space-between; margin-bottom: 10px; font-size: 14px; }
    .cred-line:last-child { margin-bottom: 0; }
    .cred-label { color: #64748B; font-weight: 500; }
    .cred-val { color: #0F172A; font-weight: bold; font-family: monospace; font-size: 15px; }
    .pwd { color: #7C3AED; background: #EDE9FE; padding: 4px 10px; border-radius: 8px; }
    .alert { background: #FEF3C7; border: 1px solid #FDE68A; border-radius: 12px; padding: 12px 16px; color: #92400E; font-size: 13px; line-height: 1.4; margin-top: 20px; }
    .footer { text-align: center; margin-top: 24px; color: #94a3b8; font-size: 12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">DAR PLUS • Administration</div>
    <h2>Bienvenue dans l'équipe, $adminName !</h2>
    <p>Votre compte administrateur sur la plateforme <strong>DAR PLUS</strong> a été créé avec succès.</p>

    <div class="credentials">
      <div class="cred-line">
        <span class="cred-label">Identifiant (Email) :</span>
        <span class="cred-val">$toEmail</span>
      </div>
      <div class="cred-line" style="margin-top: 12px;">
        <span class="cred-label">Mot de passe temporaire :</span>
        <span class="cred-val pwd">$generatedPassword</span>
      </div>
      <div class="cred-line" style="margin-top: 12px;">
        <span class="cred-label">Rôle :</span>
        <span class="cred-val">Administrateur</span>
      </div>
    </div>

    <div class="alert">
      <strong>Conseil de sécurité :</strong> Pour des raisons de confidentialité,
      nous vous recommandons de modifier ce mot de passe dès votre première
      connexion dans votre onglet <em>Profil</em>.
    </div>

    <p style="margin-top: 24px;">Vous pouvez dès à présent vous connecter pour superviser les demandes, valider les prestataires et gérer les utilisateurs.</p>

    <div style="text-align:center; margin:28px 0 12px;">
      <a href="$appUrl" style="display:inline-block; background:#0D544E; background-image:linear-gradient(135deg,#0D756F,#0D544E); color:#ffffff !important; padding:15px 30px; border-radius:12px; font-weight:700; text-decoration:none; font-size:15px; box-shadow:0 8px 18px rgba(13,84,78,.20);">Ouvrir DAR PLUS et se connecter</a>
    </div>
    <p style="text-align:center; color:#64748b; font-size:12px;">Si le bouton ne s’ouvre pas, utilisez ce lien : <a href="$appUrl" style="color:#0D756F;">$appUrl</a></p>

    <div class="footer">© $year DAR PLUS. Tous droits réservés.</div>
  </div>
</body>
</html>''';
  }

  /// Template HTML : Candidature Professionnelle Acceptée
  static String _buildProApprovedHtml({
    required String proName,
    required String serviceType,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; margin: 0; padding: 24px; }
    .card { max-width: 540px; margin: 0 auto; background: #ffffff; border-radius: 18px; padding: 32px; border: 1px solid #e2e8f0; box-shadow: 0 4px 12px rgba(0,0,0,0.05); }
    .badge { display: inline-block; background-color: #10B981; color: #ffffff; padding: 6px 14px; border-radius: 20px; font-weight: bold; font-size: 13px; margin-bottom: 16px; }
    h2 { color: #0F172A; margin-top: 0; font-size: 22px; }
    p { color: #475569; font-size: 14.5px; line-height: 1.6; }
    .highlight { background-color: #ECFDF5; border: 1px solid #A7F3D0; border-radius: 14px; padding: 18px; margin: 20px 0; color: #065F46; }
    .info-line { display: flex; justify-content: space-between; margin-bottom: 8px; font-size: 14px; }
    .info-line:last-child { margin-bottom: 0; }
    .info-label { color: #047857; font-weight: 600; }
    .info-val { color: #064E3B; font-weight: bold; }
    .cta-button { display: inline-block; background-color: #0D544E; color: #ffffff !important; padding: 14px 28px; border-radius: 12px; font-weight: bold; text-decoration: none; font-size: 15px; margin-top: 20px; text-align: center; }
    .footer { text-align: center; margin-top: 28px; color: #94a3b8; font-size: 12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">DAR PLUS • Partenaire Professionnel</div>
    <h2>Félicitations, $proName !</h2>
    <p>Nous avons le plaisir de vous informer que votre candidature en tant que professionnel sur <strong>DAR PLUS</strong> a été vérifiée et <strong>validée avec succès</strong>.</p>

    <div class="highlight">
      <div class="info-line">
        <span class="info-label">Spécialité activée :</span>
        <span class="info-val">$serviceType</span>
      </div>
      <div class="info-line" style="margin-top: 10px;">
        <span class="info-label">Statut du compte :</span>
        <span class="info-val">Actif & Vérifié</span>
      </div>
    </div>

    <p>Votre profil est dès à présent visible auprès des clients. Vous pouvez vous connecter avec vos identifiants pour accéder à votre tableau de bord, gérer vos disponibilités et recevoir des demandes d'interventions.</p>

    <div class="footer">© $year DAR PLUS. Tous droits réservés.</div>
  </div>
</body>
</html>''';
  }

  /// Template HTML : Candidature Professionnelle Rejetée (avec cause)
  static String _buildProRejectedHtml({
    required String proName,
    required String reason,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; margin: 0; padding: 24px; }
    .card { max-width: 540px; margin: 0 auto; background: #ffffff; border-radius: 18px; padding: 32px; border: 1px solid #e2e8f0; box-shadow: 0 4px 12px rgba(0,0,0,0.05); }
    .badge { display: inline-block; background-color: #EF4444; color: #ffffff; padding: 6px 14px; border-radius: 20px; font-weight: bold; font-size: 13px; margin-bottom: 16px; }
    h2 { color: #0F172A; margin-top: 0; font-size: 22px; }
    p { color: #475569; font-size: 14.5px; line-height: 1.6; }
    .reason-box { background-color: #FEF2F2; border-left: 4px solid #EF4444; border-radius: 0 12px 12px 0; padding: 18px 20px; margin: 22px 0; }
    .reason-title { color: #991B1B; font-weight: bold; font-size: 14px; margin-bottom: 6px; }
    .reason-content { color: #7F1D1D; font-size: 14.5px; line-height: 1.5; font-style: italic; }
    .footer { text-align: center; margin-top: 28px; color: #94a3b8; font-size: 12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">DAR PLUS • Candidatures</div>
    <h2>Bonjour $proName,</h2>
    <p>Nous vous remercions pour l'intérêt que vous portez à <strong>DAR PLUS</strong> et pour votre démarche d'inscription en tant que professionnel partenaire.</p>
    <p>Après examen attentif de votre dossier et des documents fournis, nous avons le regret de vous informer que votre candidature ne peut pas être validée pour le moment.</p>

    <div class="reason-box">
      <div class="reason-title">Motif indiqué par l'administration :</div>
      <div class="reason-content">« $reason »</div>
    </div>

    <p>Si vous souhaitez apporter des pièces complémentaires ou corriger vos informations pour soumettre une nouvelle candidature, n'hésitez pas à répondre à cet e-mail ou à vous réinscrire.</p>

    <div class="footer">© $year DAR PLUS. Tous droits réservés.</div>
  </div>
</body>
</html>''';
  }

  /// Template HTML pour réinitialisation de mot de passe
  static String _buildPasswordResetHtml({
    required String userName,
    required String toEmail,
    required String temporaryPassword,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8fafc; margin: 0; padding: 24px; }
    .card { max-width: 540px; margin: 0 auto; background: #ffffff; border-radius: 18px; padding: 32px; border: 1px solid #e2e8f0; box-shadow: 0 4px 12px rgba(0,0,0,0.05); }
    .badge { display: inline-block; background-color: #0D544E; color: #ffffff; padding: 6px 14px; border-radius: 20px; font-weight: bold; font-size: 13px; margin-bottom: 16px; }
    h2 { color: #0F172A; margin-top: 0; font-size: 22px; }
    p { color: #475569; font-size: 14.5px; line-height: 1.6; }
    .credentials { background-color: #f1f5f9; border-radius: 14px; padding: 20px; margin: 24px 0; border: 1px solid #cbd5e1; }
    .cred-line { display: flex; justify-content: space-between; margin-bottom: 10px; font-size: 14px; }
    .cred-line:last-child { margin-bottom: 0; }
    .cred-label { color: #64748B; font-weight: 500; }
    .cred-val { color: #0F172A; font-weight: bold; font-family: monospace; font-size: 15px; }
    .pwd { color: #0D544E; background: #E6F4F1; padding: 4px 10px; border-radius: 8px; font-size: 17px; }
    .alert { background: #FEF3C7; border: 1px solid #FDE68A; border-radius: 12px; padding: 12px 16px; color: #92400E; font-size: 13px; line-height: 1.4; margin-top: 20px; }
    .footer { text-align: center; margin-top: 24px; color: #94a3b8; font-size: 12px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">DAR PLUS • Sécurité</div>
    <h2>Réinitialisation de mot de passe</h2>
    <p>Bonjour <strong>$userName</strong>,</p>
    <p>Une demande de réinitialisation de mot de passe a été effectuée pour votre compte <strong>DAR PLUS</strong> ($toEmail).</p>

    <div class="credentials">
      <div class="cred-line">
        <span class="cred-label">Identifiant (Email) :</span>
        <span class="cred-val">$toEmail</span>
      </div>
      <div class="cred-line" style="margin-top: 14px;">
        <span class="cred-label">Nouveau mot de passe temporaire :</span>
        <span class="cred-val pwd">$temporaryPassword</span>
      </div>
    </div>

    <div class="alert">
      <strong>Important :</strong> Pour votre sécurité, utilisez ce mot de passe pour vous connecter, puis modifiez-le immédiatement depuis votre profil ou lors de l'invite de connexion.
    </div>

    <p style="margin-top: 24px; font-size: 13px; color: #64748B;">Si vous n'êtes pas à l'origine de cette demande, veuillez contacter l'administration de DAR PLUS immédiatement.</p>

    <div class="footer">© $year DAR PLUS. Tous droits réservés.</div>
  </div>
</body>
</html>''';
  }

  /// Template HTML : Notification de lien de réinitialisation de mot de passe
  static String _buildPasswordResetLinkHtml({
    required String userName,
    required String toEmail,
  }) {
    final year = DateTime.now().year;
    return '''<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
  body { margin:0; padding:0; background:#f4f4f4; font-family: 'Segoe UI', Arial, sans-serif; }
  .wrapper { max-width:580px; margin:32px auto; background:#ffffff; border-radius:16px; overflow:hidden; box-shadow:0 4px 24px rgba(0,0,0,0.08); }
  .header { background: linear-gradient(135deg, #0D544E 0%, #0a3f3a 100%); padding:36px 32px 28px; text-align:center; }
  .header h1 { color:#fff; font-size:26px; margin:0; letter-spacing:2px; font-weight:900; }
  .header p  { color:rgba(255,255,255,0.75); font-size:13px; margin:6px 0 0; }
  .body { padding:32px; }
  .greeting { font-size:17px; font-weight:700; color:#0F172A; margin-bottom:12px; }
  .text { font-size:14.5px; color:#475569; line-height:1.6; margin-bottom:20px; }
  .btn-wrap { text-align:center; margin:28px 0; }
  .btn {
    display:inline-block; background:#0D544E; color:#ffffff !important;
    text-decoration:none; padding:14px 36px; border-radius:50px;
    font-size:15px; font-weight:700; letter-spacing:0.5px;
  }
  .alert { background:#FEF3C7; border:1px solid #FDE68A; border-radius:10px; padding:12px 16px; font-size:12.5px; color:#92400E; margin:20px 0; }
  .footer { background:#F8FAFC; padding:18px 32px; text-align:center; font-size:11px; color:#94A3B8; border-top:1px solid #E2E8F0; }
</style>
</head>
<body>
<div class="wrapper">
  <div class="header">
    <h1>DAR PLUS</h1>
    <p>Des professionnels à votre service</p>
  </div>
  <div class="body">
    <div class="greeting">Bonjour $userName,</div>
    <p class="text">
      Nous avons reçu une demande de réinitialisation de mot de passe pour votre compte DAR PLUS associé à l'adresse <strong>$toEmail</strong>.
    </p>
    <p class="text">
      Un email contenant un <strong>lien sécurisé</strong> de réinitialisation vous a été envoyé par notre système. Ouvrez cet email et cliquez sur le lien pour définir un nouveau mot de passe.
    </p>
    <div class="alert">
      Si vous n'avez pas demandé cette réinitialisation, ignorez simplement cet email. Votre mot de passe actuel reste inchangé.
    </div>
    <p class="text" style="font-size:12.5px; color:#94A3B8;">
      Le lien de réinitialisation expire dans <strong>1 heure</strong>. Si vous ne le trouvez pas, vérifiez votre dossier spam.
    </p>
  </div>
  <div class="footer">
    &copy; $year DAR PLUS — Tous droits réservés<br>
    <span style="color:#CBD5E1;">Cet email a été envoyé automatiquement, merci de ne pas y répondre.</span>
  </div>
</div>
</body>
</html>''';
  }
}
