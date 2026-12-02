import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:http/http.dart' as http;

import '../models/payment_model.dart';
import 'firebase_service.dart';

/// Résultat de l'initialisation du checkout
class PaymentCheckoutInitResult {
  final bool success;
  final String? paymentId;
  final String? checkoutUrl;
  final String? errorMessage;

  PaymentCheckoutInitResult({
    required this.success,
    this.paymentId,
    this.checkoutUrl,
    this.errorMessage,
  });
}

/// Service de paiement côté client
class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  /// URL optionnelle de votre passerelle backend
  static const String? _backendApiUrl = null;

  // Cache mémoire local pour fallback hors-ligne ou tests unitaires
  static final Map<String, PaymentModel> _localPaymentsCache = {};

  bool get _isFirebaseReady => FirebaseService().isFirebaseInitialized;

  //  LANCEMENT DU CHECKOUT (SANS SECRET)

  Future<PaymentCheckoutInitResult> createCheckoutSession({
    required String bookingId,
    required String proId,
    required String proName,
    required String serviceType,
    required double baseAmount,
    double feeAmount = 2.500, // Frais de service standards DAR PLUS (en DT)
    double discountAmount = 0.0,
    required String
    paymentMethod, // 'carte_bancaire','cash'
  }) async {
    try {
      if (_isFirebaseReady) {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          throw StateError('Connectez-vous pour effectuer un paiement.');
        }
        final response = await FirebaseFunctions.instance
            .httpsCallable('createPaymentSession')
            .call({
              'bookingId': bookingId,
              'paymentMethod': paymentMethod,
              'requestId':
                  '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(0x7fffffff)}',
            });
        final data = Map<String, dynamic>.from(response.data as Map);
        final serverPaymentId = data['paymentId']?.toString();
        if (serverPaymentId == null || serverPaymentId.isEmpty) {
          throw StateError(
            'Le serveur n’a pas retourné la référence du paiement.',
          );
        }
        return PaymentCheckoutInitResult(
          success: true,
          paymentId: serverPaymentId,
        );
      }

      User? user;
      if (_isFirebaseReady) {
        try {
          user = FirebaseAuth.instance.currentUser;
        } catch (_) {}
      }
      final clientId = user?.uid ?? 'client_anon';
      final clientEmail = user?.email ?? '';

      // Nom du client depuis le profil
      String clientName = 'Client';
      if (_isFirebaseReady) {
        final userData = await FirebaseService().getCurrentUserData();
        if (userData != null && userData['fullName'] != null) {
          clientName = userData['fullName'] as String;
        }
      }

      final totalAmount = (baseAmount + feeAmount - discountAmount).clamp(
        0.0,
        999999.0,
      );
      final paymentId =
          'pay_${DateTime.now().millisecondsSinceEpoch}_${clientId.substring(0, clientId.length > 5 ? 5 : clientId.length)}';
      final transactionRef = 'TXN-DAR-${DateTime.now().millisecondsSinceEpoch}';

      //  Si une API backend externe est configurée, on l'appelle avec le token Firebase JWT
      if (_backendApiUrl != null && _backendApiUrl!.isNotEmpty) {
        final idToken = await user?.getIdToken();
        final response = await http.post(
          Uri.parse('$_backendApiUrl/create-checkout-session'),
          headers: {
            'Content-Type': 'application/json',
            if (idToken != null) 'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'paymentId': paymentId,
            'bookingId': bookingId,
            'clientId': clientId,
            'clientEmail': clientEmail,
            'clientName': clientName,
            'proId': proId,
            'proName': proName,
            'serviceType': serviceType,
            'baseAmount': baseAmount,
            'feeAmount': feeAmount,
            'discountAmount': discountAmount,
            'totalAmount': totalAmount,
            'currency': 'DT',
            'paymentMethod': paymentMethod,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          return PaymentCheckoutInitResult(
            success: true,
            paymentId: data['paymentId']?.toString() ?? paymentId,
            checkoutUrl: data['checkoutUrl']?.toString(),
          );
        } else {
          return PaymentCheckoutInitResult(
            success: false,
            errorMessage:
                'Échec de la création de session serveur (${response.statusCode})',
          );
        }
      }

      //  Enregistrement dans Firestore avec statut STRICT "en_attente"
      final newPayment = PaymentModel(
        id: paymentId,
        bookingId: bookingId,
        clientId: clientId,
        clientName: clientName,
        clientEmail: clientEmail,
        proId: proId,
        proName: proName,
        serviceType: serviceType,
        baseAmount: baseAmount,
        feeAmount: feeAmount,
        discountAmount: discountAmount,
        totalAmount: totalAmount,
        currency: 'DT',
        status: PaymentStatus.pending, // Toujours "en_attente" initialement
        paymentMethod: paymentMethod,
        transactionRef: transactionRef,
        createdAt: DateTime.now(),
      );

      _localPaymentsCache[paymentId] = newPayment;

      return PaymentCheckoutInitResult(success: true, paymentId: paymentId);
    } catch (e) {
      debugPrint('Erreur createCheckoutSession: $e');
      return PaymentCheckoutInitResult(
        success: false,
        errorMessage: 'Erreur lors de l\'initialisation du paiement: $e',
      );
    }
  }

  // ÉCOUTE DU STATUT CONFIRMÉ CÔTÉ SERVEUR 


  Stream<PaymentModel?> streamPaymentStatus(String paymentId) {
    if (_isFirebaseReady) {
      return FirebaseFirestore.instance
          .collection('payments')
          .doc(paymentId)
          .snapshots()
          .map((snapshot) {
            if (!snapshot.exists || snapshot.data() == null) {
              return _localPaymentsCache[paymentId];
            }
            final model = PaymentModel.fromMap(snapshot.data()!, snapshot.id);
            _localPaymentsCache[paymentId] = model;
            return model;
          });
    }

    // Fallback stream local
    return Stream.periodic(
      const Duration(seconds: 1),
      (_) => _localPaymentsCache[paymentId],
    );
  }

  /// Récupérer les détails d'un paiement ponctuellement
  Future<PaymentModel?> getPayment(String paymentId) async {
    try {
      if (_isFirebaseReady) {
        final doc = await FirebaseFirestore.instance
            .collection('payments')
            .doc(paymentId)
            .get();
        if (doc.exists && doc.data() != null) {
          final model = PaymentModel.fromMap(doc.data()!, doc.id);
          _localPaymentsCache[paymentId] = model;
          return model;
        }
      }
      return _localPaymentsCache[paymentId];
    } catch (e) {
      debugPrint('Erreur getPayment: $e');
      return _localPaymentsCache[paymentId];
    }
  }

  //  HISTORIQUE DES PAIEMENTS CÔTÉ CLIENT 

  /// Écoute la liste de tous les paiements du client actuellement connecté
  Stream<List<PaymentModel>> streamClientPayments() {
    User? user;
    if (_isFirebaseReady) {
      try {
        user = FirebaseAuth.instance.currentUser;
      } catch (_) {}
    }
    final clientId = user?.uid;

    if (_isFirebaseReady && clientId != null) {
      return FirebaseFirestore.instance
          .collection('payments')
          .where('clientId', isEqualTo: clientId)
          .snapshots()
          .map((snapshot) {
            final list = snapshot.docs
                .map((doc) => PaymentModel.fromMap(doc.data(), doc.id))
                .toList();

            // Tri par date décroissante
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
          });
    }

    // Fallback mémoire locale
    final list = _localPaymentsCache.values
        .where((p) => p.clientId == (clientId ?? 'client_anon'))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Stream.value(list);
  }

  //  ANNULATION PAR LE CLIENT

  /// Demander l'annulation d'une session de paiement en attente
  Future<bool> cancelPayment(String paymentId) async {
    try {
      final current = await getPayment(paymentId);
      if (current == null || current.status != PaymentStatus.pending) {
        return false; // On ne peut annuler qu'un paiement en attente
      }

      final updated = PaymentModel(
        id: current.id,
        bookingId: current.bookingId,
        clientId: current.clientId,
        clientName: current.clientName,
        clientEmail: current.clientEmail,
        proId: current.proId,
        proName: current.proName,
        serviceType: current.serviceType,
        baseAmount: current.baseAmount,
        grossAmount: current.grossAmount,
        feeAmount: current.feeAmount,
        discountAmount: current.discountAmount,
        totalAmount: current.totalAmount,
        commissionPercentage: current.commissionPercentage,
        commissionAmount: current.commissionAmount,
        professionalNetAmount: current.professionalNetAmount,
        currency: current.currency,
        status: PaymentStatus.cancelled,
        paymentMethod: current.paymentMethod,
        paymentProvider: current.paymentProvider,
        transactionRef: current.transactionRef,
        failureReason: 'Annulé par l\'utilisateur',
        isSandbox: current.isSandbox,
        createdAt: current.createdAt,
        updatedAt: DateTime.now(),
      );

      _localPaymentsCache[paymentId] = updated;

      if (_isFirebaseReady) {
        await FirebaseFunctions.instance
            .httpsCallable('cancelSandboxPayment')
            .call({'paymentId': paymentId});

        // Journal de sécurité
        await FirebaseService().logSecurityEvent(
          action: 'CANCEL_PAYMENT',
          actorEmail: current.clientEmail.isNotEmpty
              ? current.clientEmail
              : 'Client',
          target: current.proName,
          details: 'Session de paiement $paymentId annulée par le client',
        );
      }
      return true;
    } catch (e) {
      debugPrint('Erreur cancelPayment: $e');
      return false;
    }
  }

  //  SIMULATEUR SERVEUR / TEST (DEV UNIQUEMENT) 

 
  Future<void> simulateServerWebhookResponse(
    String paymentId, {
    required bool shouldSucceed,
    String? failReason,
  }) async {
    if (_isFirebaseReady) {
      throw StateError(
        'Un paiement Firebase doit être confirmé par le serveur de paiement.',
      );
    }

    await Future.delayed(const Duration(seconds: 3));

    final current = await getPayment(paymentId);
    if (current == null || current.status != PaymentStatus.pending) return;

    final newStatus = shouldSucceed
        ? PaymentStatus.success
        : PaymentStatus.failed;
    final reason = shouldSucceed
        ? null
        : (failReason ??
              'Solde insuffisant ou transaction refusée par la banque.');

    final updated = PaymentModel(
      id: current.id,
      bookingId: current.bookingId,
      clientId: current.clientId,
      clientName: current.clientName,
      clientEmail: current.clientEmail,
      proId: current.proId,
      proName: current.proName,
      serviceType: current.serviceType,
      baseAmount: current.baseAmount,
      grossAmount: current.grossAmount,
      feeAmount: current.feeAmount,
      discountAmount: current.discountAmount,
      totalAmount: current.totalAmount,
      commissionPercentage: current.commissionPercentage,
      commissionAmount: current.commissionAmount,
      professionalNetAmount: current.professionalNetAmount,
      currency: current.currency,
      status: newStatus,
      paymentMethod: current.paymentMethod,
      paymentProvider: current.paymentProvider,
      transactionRef: current.transactionRef,
      failureReason: reason,
      isSandbox: current.isSandbox,
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );

    _localPaymentsCache[paymentId] = updated;
  }

  //  6. PARCOURS COMPLET SANDBOX (STRIPE TEST ) 


  Future<PaymentModel> processOnlineSandboxPayment({
    required String bookingId,
    required String proId,
    required String proName,
    required String serviceType,
    required double baseAmount,
    required double feeAmount,
    required double discountAmount,
    required double totalAmount,
    required String
    gateway, // 'stripe_test'
    required String paymentMethod, // 'carte_bancaire', 'cash'
    required bool isSubscription,
    required String requestId,
    String? promoCode,
    String? testCardNumber,
  }) async {
    User? user;
    if (_isFirebaseReady) {
      user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Connectez-vous pour effectuer un paiement.');
      }

      try {
        final response = await FirebaseFunctions.instance
            .httpsCallable('processSandboxPayment')
            .call({
              'bookingId': bookingId,
              'gateway': gateway,
              'paymentMethod': paymentMethod,
              'isSubscription': isSubscription,
              'requestId': requestId,
              'promoCode': promoCode,
              'testCardNumber': testCardNumber ?? '',
            });
        final responseData = Map<String, dynamic>.from(response.data as Map);
        final paymentId = responseData['paymentId']?.toString();
        if (paymentId == null || paymentId.isEmpty) {
          throw StateError(
            'Le serveur n’a pas retourné la référence du paiement.',
          );
        }
        final payment = await getPayment(paymentId);
        if (payment == null) {
          throw StateError('Le paiement créé par le serveur est introuvable.');
        }
        return payment;
      } on FirebaseFunctionsException catch (error) {
        if (error.code != 'not-found') rethrow;
        debugPrint(
          'Cloud Function absente; enregistrement du paiement sandbox via Firestore.',
        );
        return _simulateLocalSandboxPayment(
          bookingId: bookingId,
          proId: proId,
          proName: proName,
          serviceType: serviceType,
          baseAmount: baseAmount,
          feeAmount: feeAmount,
          discountAmount: discountAmount,
          totalAmount: totalAmount,
          gateway: gateway,
          paymentMethod: paymentMethod,
          isSubscription: isSubscription,
          testCardNumber: testCardNumber,
          requestId: requestId,
          promoCode: promoCode,
        );
      }
    }

    return _simulateLocalSandboxPayment(
      bookingId: bookingId,
      proId: proId,
      proName: proName,
      serviceType: serviceType,
      baseAmount: baseAmount,
      feeAmount: feeAmount,
      discountAmount: discountAmount,
      totalAmount: totalAmount,
      gateway: gateway,
      paymentMethod: paymentMethod,
      isSubscription: isSubscription,
      testCardNumber: testCardNumber,
      requestId: requestId,
      promoCode: promoCode,
    );
  }

  Future<PaymentModel> _simulateLocalSandboxPayment({
    required String bookingId,
    required String proId,
    required String proName,
    required String serviceType,
    required double baseAmount,
    required double feeAmount,
    required double discountAmount,
    required double totalAmount,
    required String gateway,
    required String paymentMethod,
    required bool isSubscription,
    required String requestId,
    String? promoCode,
    String? testCardNumber,
  }) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (isSubscription) {
      throw StateError(
        'Les abonnements nécessitent le serveur Firebase déployé.',
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    final clientId = user?.uid ?? 'client_anon';
    final clientEmail = user?.email ?? '';
    var clientName = user?.displayName ?? 'Client';
    if (_isFirebaseReady && user != null) {
      try {
        final profile = await FirebaseService().getCurrentUserData();
        clientName = profile?['fullName']?.toString() ?? clientName;
      } catch (_) {}
    }

    if (_isFirebaseReady && user == null) {
      throw StateError('Connectez-vous pour effectuer un paiement.');
    }
    final safeRequestId = requestId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final paymentId = 'pay_local_sb_${clientId}_$safeRequestId';
    final cardNumber = (testCardNumber ?? '').replaceAll(' ', '');
    final shouldSucceed =
        !cardNumber.endsWith('0002') &&
        !cardNumber.toLowerCase().contains('fail');
    final status = shouldSucceed ? PaymentStatus.success : PaymentStatus.failed;
    final reason = shouldSucceed
        ? null
        : 'La carte de test a été refusée par la passerelle de test.';

    String txnRef;
    if (gateway == 'stripe_test') {
      txnRef = 'TXN-STRIPE-SANDBOX-${DateTime.now().millisecondsSinceEpoch}';
    } else if (gateway == 'konnect_sandbox') {
      txnRef = 'TXN-KONNECT-SANDBOX-${DateTime.now().millisecondsSinceEpoch}';
    } else {
      txnRef = 'TXN-FLOUCI-SANDBOX-${DateTime.now().millisecondsSinceEpoch}';
    }

    final grossAmount =
        ((baseAmount - discountAmount).clamp(0, 999999) * 1000).round() / 1000;
    var commissionPercentage = 10.0;
    var commissionActive = true;
    if (_isFirebaseReady) {
      final settings = await FirebaseFirestore.instance
          .collection('platform_settings')
          .doc('commission')
          .get();
      if (settings.exists) {
        final data = settings.data()!;
        commissionPercentage =
            (data['commissionPercentage'] as num?)?.toDouble() ?? 10;
        commissionActive = data['isActive'] != false;
      }
    }
    commissionPercentage = commissionPercentage.clamp(0, 100);
    final commissionAmount = shouldSucceed && commissionActive
        ? (grossAmount * commissionPercentage / 100 * 1000).round() / 1000
        : 0.0;
    final professionalNetAmount = shouldSucceed
        ? (grossAmount - commissionAmount).clamp(0, 999999)
        : 0.0;
    final now = DateTime.now();
    final payment = PaymentModel(
      id: paymentId,
      bookingId: bookingId,
      clientId: clientId,
      clientName: clientName,
      clientEmail: clientEmail,
      proId: proId,
      proName: proName,
      serviceType: serviceType,
      baseAmount: baseAmount,
      grossAmount: grossAmount,
      feeAmount: feeAmount,
      discountAmount: discountAmount,
      totalAmount: totalAmount,
      commissionPercentage: commissionPercentage,
      commissionAmount: commissionAmount,
      professionalNetAmount: professionalNetAmount.toDouble(),
      currency: 'DT',
      status: status,
      paymentMethod: paymentMethod,
      transactionRef: txnRef,
      failureReason: reason,
      paymentProvider: _isFirebaseReady
          ? 'local_simulation'
          : 'local_simulation_memory',
      isSandbox: true,
      createdAt: now,
      updatedAt: now,
    );

    if (_isFirebaseReady && user != null) {
      final firestore = FirebaseFirestore.instance;
      final paymentRef = firestore.collection('payments').doc(paymentId);
      final bookingRef = firestore.collection('bookings').doc(bookingId);
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(paymentRef);
        if (existing.exists) return;
        final bookingSnapshot = await transaction.get(bookingRef);
        if (!bookingSnapshot.exists) {
          throw StateError('Réservation introuvable.');
        }
        final booking = bookingSnapshot.data()!;
        if (booking['clientId'] != clientId ||
            booking['proId'] != proId ||
            booking['status'] != 'confirmee' ||
            booking['paymentStatus'] == 'paye') {
          throw StateError(
            'Cette réservation ne peut pas être réglée dans son état actuel.',
          );
        }

        final paymentData = <String, dynamic>{
          ...payment.toMap(),
          'paymentStatus': shouldSucceed ? 'confirmed' : 'failed',
          'gateway': gateway,
          'isSubscription': false,
          if (promoCode?.trim().isNotEmpty == true)
            'promoCode': promoCode!.trim().toUpperCase(),
          'confirmedAt': shouldSucceed ? Timestamp.fromDate(now) : null,
        }..removeWhere((_, value) => value == null);
        transaction.set(paymentRef, paymentData);
        if (shouldSucceed) {
          transaction.update(bookingRef, {
            'paymentStatus': 'paye',
            'paymentId': paymentId,
            'paidAmount': totalAmount,
            'commissionPercentage': commissionPercentage,
            'commissionAmount': commissionAmount,
            'professionalNetAmount': professionalNetAmount,
            'paidAt': FieldValue.serverTimestamp(),
          });
        }
      });
    }

    _localPaymentsCache[paymentId] = payment;

    return payment;
  }
}
