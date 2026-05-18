import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// FirebaseService class нь Firebase-тэй холбоотой бүх үндсэн үйлдлийг нэг дор цуглуулсан.
// Screen бүр дотор Firestore/Auth код бичвэл давхардал их болно.
// Тиймээс register, user profile, transaction, bill, receipt зэрэг үйлдлийг энд method болгож салгасан.
class FirebaseService {
  // Cloud Firestore-ийн instance.
  // Энэ object-оор users, bills, transactions, receipts collection-ууд руу хандана.
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Firebase Authentication-ийн instance.
  // Одоогийн login хийсэн хэрэглэгчийн uid, email зэргийг авахад ашиглана.
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Одоогийн login хийсэн хэрэглэгчийн uid-г буцаана.
  // Хэрвээ хэрэглэгч login хийгээгүй бол null буцна.
  static String? get currentUserId => _auth.currentUser?.uid;

  // Одоогийн хэрэглэгчийн Firestore document reference-ийг авч байна.
  // Манай database structure:
  // users/{uid}
  //
  // uid бүр Firebase Authentication дээрх user id-тэй адил байна.
  // Ингэснээр хэрэглэгч бүр өөрийн balance, bills, receipts, transactions-тэй байна.
  static DocumentReference<Map<String, dynamic>>? get _userRef {
    final uid = currentUserId;

    // Login хийгээгүй үед uid байхгүй тул null буцаана.
    if (uid == null) return null;

    // users collection дотроос тухайн uid-тэй document-ийг зааж байна.
    return _db.collection('users').doc(uid);
  }

  // Register хийсний дараа шинэ хэрэглэгчийн үндсэн profile мэдээллийг Firestore-д хадгална.
  //
  // Firebase Authentication нь зөвхөн email/password login мэдээллийг хадгална.
  // Харин app-д хэрэгтэй name, balance, createdAt зэрэг нэмэлт мэдээллийг
  // Firestore-ийн users/{uid} document дээр хадгалж байна.
  static Future<void> createUserProfile({
    required String uid,
    required String name,
    required String email,
  }) async {
    final userRef = _db.collection('users').doc(uid);

    await userRef.set({
      // Register form-оос авсан хэрэглэгчийн нэр.
      'name': name,

      // Register form-оос авсан email.
      'email': email,

      // Шинэ хэрэглэгчийн wallet balance 0-оос эхэлнэ.
      // Demo static balance ашиглахгүй, real app шиг хэрэглэгч өөрөө top up хийнэ.
      'balance': 0.00,

      // Хэрэглэгчийн profile анх үүссэн цаг.
      'createdAt': FieldValue.serverTimestamp(),

      // Хамгийн сүүлд update хийгдсэн цаг.
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Одоогийн хэрэглэгчийн profile мэдээллийг realtime stream-ээр уншина.
  //
  // Энэ method-ийг Home, Wallet, Profile screen дээр ашиглаж байна.
  // Firestore дээр balance эсвэл name өөрчлөгдвөл screen автоматаар update болно.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfileStream() {
    final userRef = _userRef;

    // Login хийгээгүй үед хоосон stream буцаана.
    if (userRef == null) {
      return const Stream.empty();
    }

    // users/{uid} document-ийн өөрчлөлтийг realtime сонсож байна.
    return userRef.snapshots();
  }

  // User profile-ийг нэг удаа унших method.
  //
  // Stream биш, зөвхөн тухайн мөчийн data хэрэгтэй үед ашиглана.
  // Жишээ нь balance шалгах, profile data нэг удаа авах зэрэгт тохиромжтой.
  static Future<DocumentSnapshot<Map<String, dynamic>>?>
  getUserProfileOnce() async {
    final userRef = _userRef;

    if (userRef == null) {
      return null;
    }

    return userRef.get();
  }

  // Орлого, зарлага, wallet top up зэрэг бүх transaction-ийг хадгална.
  //
  // type талбарын утга:
  // income  -> орлого, balance нэмэгдэнэ
  // topup   -> wallet цэнэглэлт, balance нэмэгдэнэ
  // expense -> зарлага, balance хасагдана
  //
  // Firestore path:
  // users/{uid}/transactions/{transactionId}
  static Future<void> addTransaction({
    required String title,
    required String type,
    required double amount,
    String? note,
  }) async {
    final userRef = _userRef;
    if (userRef == null) return;

    // Шинэ transaction document-ийн reference үүсгэж байна.
    // doc() гэж хоосон дуудахад Firestore өөрөө random id үүсгэнэ.
    final transactionRef = userRef.collection('transactions').doc();

    // balance дээр нэмэх эсвэл хасах дүнг энд тооцоолж байна.
    double balanceChange = 0.0;

    if (type == 'income' || type == 'topup') {
      // Орлого болон top up үед balance нэмэгдэнэ.
      balanceChange = amount;
    } else if (type == 'expense') {
      // Зарлага үед balance хасагдана.
      balanceChange = -amount;
    }

    // Batch ашиглаж transaction нэмэх болон balance update хийх үйлдлийг
    // нэг дор commit хийж байна.
    //
    // Ингэснээр transaction хадгалагдсан мөртлөө balance update хийгдэхгүй үлдэх
    // эрсдэлийг багасгана.
    final batch = _db.batch();

    // Transaction history-д шинэ document хадгалж байна.
    batch.set(transactionRef, {
      'title': title,
      'type': type,
      'amount': amount,
      'note': note ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // users/{uid} document дээрх balance field-ийг update хийж байна.
    // FieldValue.increment нь одоогийн balance дээр balanceChange-г нэмнэ.
    batch.update(userRef, {
      'balance': FieldValue.increment(balanceChange),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Дээр бэлдсэн бүх batch үйлдлийг Firebase рүү илгээж байна.
    await batch.commit();
  }

  // Transaction list-ийг realtime байдлаар уншина.
  //
  // Home screen дээр сүүлийн хэдэн гүйлгээг харуулахад,
  // Wallet screen дээр бүх transaction харуулахад,
  // Statistics screen дээр орлого/зарлага тооцоход ашиглаж болно.
  static Stream<QuerySnapshot<Map<String, dynamic>>> getTransactionsStream() {
    final userRef = _userRef;

    if (userRef == null) {
      return const Stream.empty();
    }

    // transactions collection-ийг createdAt field-ээр шинэ нь эхэндээ байхаар эрэмбэлж байна.
    return userRef
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Pending bill нэмэх method.
  //
  // Хэрэглэгч app дотроос төлөх ёстой bill нэмэх үед энэ method дуудагдана.
  // Энэ үед balance-аас мөнгө хасахгүй, зөвхөн pending bill list-д хадгална.
  //
  // Firestore path:
  // users/{uid}/bills/{billId}
  static Future<void> addBill({
    required String title,
    required double amount,
    required double fee,
    required String dueDate,
    String? icon,
  }) async {
    final userRef = _userRef;
    if (userRef == null) return;

    await userRef.collection('bills').add({
      // Bill-ийн нэр. Жишээ: Netflix, Internet, Electricity.
      'title': title,

      // Үндсэн төлбөрийн дүн.
      'amount': amount,

      // Нэмэлт шимтгэл. Байхгүй бол 0 гэж хадгална.
      'fee': fee,

      // Нийт төлөх дүн.
      'total': amount + fee,

      // Анх нэмэх үед төлөгдөөгүй тул pending байна.
      'status': 'pending',

      // Төлөх огноо.
      'dueDate': dueDate,

      // UI дээр ямар icon гаргахыг ялгахад ашиглаж байгаа жижиг string.
      'icon': icon ?? '',

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Pending bill-үүдийг realtime байдлаар уншина.
  //
  // Зөвхөн status нь pending байгаа bill-үүдийг авч байна.
  // Bill төлөгдөөд status нь paid болох үед pending list-ээс автоматаар алга болно.
  static Stream<QuerySnapshot<Map<String, dynamic>>> getPendingBillsStream() {
    final userRef = _userRef;

    if (userRef == null) {
      return const Stream.empty();
    }

    return userRef
        .collection('bills')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // Нэг bill-ийг id-аар нь realtime унших method.
  //
  // Одоогоор ихэнх screen-д bill data-г arguments-аар дамжуулж байгаа.
  // Гэхдээ bill details эсвэл payment screen дээр Firestore-оос шууд унших хэрэг гарвал
  // энэ method-ийг ашиглаж болно.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> getBillStream(
      String billId,
      ) {
    final userRef = _userRef;

    if (userRef == null) {
      return const Stream.empty();
    }

    return userRef.collection('bills').doc(billId).snapshots();
  }

  // Bill төлөх үндсэн method.
  //
  // Энэ method нэг төлбөр төлөгдөх үед дараах ажлуудыг хийдэг:
  // 1. Төлөх гэж байгаа bill document-ийг уншина.
  // 2. Хэрэглэгчийн wallet balance-ийг уншина.
  // 3. Түрийвчээр төлж байгаа бол balance хүрэлцэх эсэхийг шалгана.
  // 4. Receipt document үүсгэнэ.
  // 5. Transaction history-д expense нэмнэ.
  // 6. Bill-ийн status-ийг paid болгож update хийнэ.
  // 7. Түрийвчээр төлсөн бол wallet balance-аас нийт дүнг хасна.
  //
  // deductFromWallet:
  // true  -> Түрийвчээр төлж байна. Wallet balance-аас total дүн хасагдана.
  // false -> Дебит картаар төлж байна. Wallet balance хасагдахгүй.
  //
  // Энэ method дээр Firestore transaction ашиглаж байгаа.
  // Transaction ашигласнаар balance унших, balance шалгах, receipt үүсгэх,
  // bill paid болгох, balance update хийх үйлдлүүд нэг atomic process болно.
  //
  // Өөрөөр хэлбэл wallet payment хийх үед balance хүрэлцэхгүй бол
  // receipt үүсэхгүй, transaction нэмэгдэхгүй, bill paid болохгүй.
  static Future<String?> payBillAndSaveReceipt({
    required String billId,
    required String paymentMethod,
    bool deductFromWallet = true,
  }) async {
    final userRef = _userRef;

    // Login хийгээгүй үед userRef байхгүй тул payment хийх боломжгүй.
    if (userRef == null) return null;

    // Төлөх гэж байгаа bill-ийн document reference.
    // Firestore path:
    // users/{uid}/bills/{billId}
    final billRef = userRef.collection('bills').doc(billId);

    // Шинээр үүсгэх receipt document-ийн reference.
    // doc() гэж хоосон дуудахад Firestore өөрөө random id үүсгэнэ.
    //
    // Энэ reference-ийг transaction-оос өмнө үүсгэж байгаа.
    // Учир нь дараа нь bill document дээр receiptId хадгалах хэрэгтэй.
    final receiptRef = userRef.collection('receipts').doc();

    // Transaction history-д нэмэгдэх шинэ document-ийн reference.
    final transactionRef = userRef.collection('transactions').doc();

    // Receipt дээр харуулах transaction дугаар.
    // Одоогоор timestamp ашиглаж давтагдах магадлал багатай дугаар үүсгэж байна.
    final transactionNumber = DateTime.now().millisecondsSinceEpoch.toString();

    // Firestore transaction дотор бүх payment logic-ийг хийж байна.
    //
    // runTransaction-ийн давуу тал:
    // - Эхлээд bill болон user balance-ийг уншина.
    // - Дараа нь balance хүрэлцэх эсэхийг шалгана.
    // - Хэрвээ бүх зүйл зөв бол receipt, transaction, bill update, balance update хийнэ.
    // - Хэрвээ алдаа гарвал бүх үйлдэл цуцлагдана.
    final resultReceiptId = await _db.runTransaction<String?>(
          (transaction) async {
        // Bill document-ийг transaction дотор уншиж байна.
        // Transaction дотор уншсан document дээр дараа нь update хийхэд илүү найдвартай.
        final billSnapshot = await transaction.get(billRef);

        // Ийм bill байхгүй бол null буцаана.
        if (!billSnapshot.exists) {
          return null;
        }

        final billData = billSnapshot.data();

        // Document байгаа боловч data нь null байвал payment үргэлжлэх боломжгүй.
        if (billData == null) {
          return null;
        }

        // Хэрэглэгчийн profile document-ийг transaction дотор уншиж байна.
        // Энэ document дээр balance хадгалагддаг.
        final userSnapshot = await transaction.get(userRef);
        final userData = userSnapshot.data();

        // Одоогийн wallet balance.
        // Firestore дээр number төрөлтэй хадгалагдсан бол double болгож авна.
        final currentBalance = userData?['balance'] is num
            ? (userData?['balance'] as num).toDouble()
            : 0.0;

        // Bill-ийн нэр.
        final billTitle = billData['title']?.toString() ?? 'Bill';

        // Bill-ийн үндсэн төлбөрийн дүн.
        final amount = billData['amount'] is num
            ? (billData['amount'] as num).toDouble()
            : 0.0;

        // Bill-ийн шимтгэл.
        final fee = billData['fee'] is num
            ? (billData['fee'] as num).toDouble()
            : 0.0;

        // Нийт төлөх дүн.
        // Firestore дээр total field байвал түүнийг ашиглана.
        // Байхгүй бол amount + fee гэж тооцоолж байна.
        final total = billData['total'] is num
            ? (billData['total'] as num).toDouble()
            : amount + fee;

        // Bill аль хэдийн paid болсон эсэхийг шалгаж байна.
        // Ингэснээр нэг bill-ийг давхар төлөхөөс хамгаална.
        final status = billData['status']?.toString() ?? 'pending';

        if (status == 'paid') {
          throw Exception('Энэ төлбөр аль хэдийн төлөгдсөн байна');
        }

        // Түрийвчээр төлөх үед balance хүрэлцэх эсэхийг transaction дотор шалгаж байна.
        // Энэ нь өмнөх batch хувилбараас илүү зөв.
        //
        // Хэрвээ balance хүрэлцэхгүй бол Exception шиднэ.
        // Exception гарсан үед transaction бүхэлдээ цуцлагдана.
        if (deductFromWallet && currentBalance < total) {
          throw Exception('Үлдэгдэл хүрэлцэхгүй байна');
        }

        // QR code-д оруулах текстэн мэдээлэл.
        // BillSuccessScreen дээр qrData-г уншаад QR image болгон харуулдаг.
        final qrData =
            'Receipt\n'
            'Bill: $billTitle\n'
            'Amount: $amount\n'
            'Fee: $fee\n'
            'Total: $total\n'
            'Payment: $paymentMethod\n'
            'Deduct From Wallet: $deductFromWallet\n'
            'Transaction: $transactionNumber';

        // Receipt document үүсгэж байна.
        //
        // Firestore path:
        // users/{uid}/receipts/{receiptId}
        //
        // Энэ receipt-ийг BillSuccessScreen дээр уншиж,
        // төлбөрийн дэлгэрэнгүй, QR code, transaction number, paidAt зэргийг харуулна.
        transaction.set(receiptRef, {
          'billId': billId,
          'billTitle': billTitle,
          'amount': amount,
          'fee': fee,
          'total': total,
          'paymentMethod': paymentMethod,
          'deductFromWallet': deductFromWallet,
          'transactionNumber': transactionNumber,
          'qrData': qrData,
          'paidAt': FieldValue.serverTimestamp(),
        });

        // Transaction history-д expense document нэмнэ.
        //
        // Firestore path:
        // users/{uid}/transactions/{transactionId}
        //
        // Энэ transaction HomeScreen, WalletScreen, StatisticsScreen дээр харагдана.
        transaction.set(transactionRef, {
          'title': billTitle,
          'type': 'expense',
          'amount': total,
          'note': deductFromWallet
              ? 'Bill payment from wallet'
              : 'Bill payment from debit card',
          'paymentMethod': paymentMethod,
          'deductFromWallet': deductFromWallet,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Bill document-ийг paid болгож update хийж байна.
        //
        // Энэ update хийгдсэний дараа getPendingBillsStream() дээр
        // status == pending filter-д орохгүй тул pending list-ээс автоматаар алга болно.
        transaction.update(billRef, {
          'status': 'paid',
          'paidAt': FieldValue.serverTimestamp(),
          'receiptId': receiptRef.id,
          'paymentMethod': paymentMethod,
          'deductFromWallet': deductFromWallet,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Хэрэглэгчийн wallet balance update.
        //
        // deductFromWallet true:
        // - Түрийвчээр төлсөн тул balance-аас total дүнг хасна.
        //
        // deductFromWallet false:
        // - Дебит картаар төлсөн тул balance хасахгүй.
        // - Зөвхөн updatedAt шинэчилнэ.
        if (deductFromWallet) {
          transaction.update(userRef, {
            'balance': FieldValue.increment(-total),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(userRef, {
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // Transaction амжилттай дуусвал receipt id-г буцаана.
        // Энэ id дараа нь BillSuccessScreen рүү arguments-аар дамжина.
        return receiptRef.id;
      },
    );

    return resultReceiptId;
  }

  // Receipt document-ийг id-аар нь realtime уншина.
  //
  // BillSuccessScreen дээр receiptId argument-аар ирдэг.
  // Тэр receiptId-г ашиглаад Firestore-оос receipt data уншиж,
  // QR code, transaction number, paid date/time, payment method зэргийг харуулна.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> getReceiptStream(
      String receiptId,
      ) {
    final userRef = _userRef;

    if (userRef == null) {
      return const Stream.empty();
    }

    return userRef.collection('receipts').doc(receiptId).snapshots();
  }
}