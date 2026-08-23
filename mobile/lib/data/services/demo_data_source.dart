import 'dart:math';
import '../../domain/models/analytics_summary.dart';
import '../../domain/models/payment_request.dart';
import '../../domain/models/transaction_record.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/virtual_card.dart';
import '../../domain/models/wallet.dart';

/// Stateful in-memory demo data source mirroring the backend PostgreSQL seed
/// so the Flutter app delivers the full experience immediately without a live DB.
class DemoDataSource {
  DemoDataSource() {
    _seedInitialState();
  }

  late UserProfile user;
  late Wallet wallet;
  late List<TransactionRecord> transactions;
  late List<VirtualCard> cards;
  late List<PaymentRequest> requests;
  late List<ContactPerson> contacts;

  void _seedInitialState() {
    final now = DateTime.now();
    user = const UserProfile(
      id: 'demo-user-jatin',
      fullName: 'Jatin Killamsetty',
      email: 'jatin@finpay.app',
      phone: '+91 98765 43210',
      handle: 'jatin',
      avatarColorHex: '#00B88A',
      kycTier: 'premium',
    );

    wallet = const Wallet(
      id: 'demo-wallet-1',
      currency: 'INR',
      balanceMinor: 14852050,
      dailyLimitMinor: 10000000,
      singleLimitMinor: 2500000,
      isFrozen: false,
      version: 1,
    );

    contacts = const <ContactPerson>[
      ContactPerson(id: 'c1', fullName: 'Ananya Sharma', handle: 'ananya', avatarColorHex: '#5468FF', isFavorite: true),
      ContactPerson(id: 'c2', fullName: 'Rohan Verma', handle: 'rohan', avatarColorHex: '#F59E0B', isFavorite: true),
      ContactPerson(id: 'c3', fullName: 'Maya Nair', handle: 'maya', avatarColorHex: '#EC4899', isFavorite: true),
      ContactPerson(id: 'c4', fullName: 'Kabir Patel', handle: 'kabir', avatarColorHex: '#06B6D4'),
      ContactPerson(id: 'c5', fullName: 'Priya Menon', handle: 'priya', avatarColorHex: '#8B5CF6'),
    ];

    cards = <VirtualCard>[
      const VirtualCard(
        id: 'card-1',
        label: 'FinPay Obsidian',
        brand: 'VISA',
        theme: 'obsidian',
        last4: '4829',
        maskedNumber: '•••• •••• •••• 4829',
        expiryMonth: 9,
        expiryYear: 2030,
        isFrozen: false,
        onlineEnabled: true,
        contactlessEnabled: true,
        internationalEnabled: true,
        monthlyLimitMinor: 15000000,
        spentThisMonthMinor: 3420050,
      ),
      const VirtualCard(
        id: 'card-2',
        label: 'Everyday Emerald',
        brand: 'MASTERCARD',
        theme: 'emerald',
        last4: '7314',
        maskedNumber: '•••• •••• •••• 7314',
        expiryMonth: 4,
        expiryYear: 2029,
        isFrozen: false,
        onlineEnabled: true,
        contactlessEnabled: true,
        internationalEnabled: false,
        monthlyLimitMinor: 5000000,
        spentThisMonthMinor: 1285000,
      ),
      const VirtualCard(
        id: 'card-3',
        label: 'Travel Indigo',
        brand: 'VISA',
        theme: 'indigo',
        last4: '9052',
        maskedNumber: '•••• •••• •••• 9052',
        expiryMonth: 11,
        expiryYear: 2031,
        isFrozen: true,
        onlineEnabled: true,
        contactlessEnabled: false,
        internationalEnabled: true,
        monthlyLimitMinor: 10000000,
        spentThisMonthMinor: 0,
      ),
    ];

    requests = <PaymentRequest>[
      PaymentRequest(
        id: 'req-1',
        direction: 'incoming',
        counterpartyName: 'Rohan Verma',
        counterpartyHandle: 'rohan',
        counterpartyColor: '#F59E0B',
        amountMinor: 125000,
        currency: 'INR',
        note: 'Weekend concert ticket share',
        status: 'pending',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      PaymentRequest(
        id: 'req-2',
        direction: 'outgoing',
        counterpartyName: 'Kabir Patel',
        counterpartyHandle: 'kabir',
        counterpartyColor: '#06B6D4',
        amountMinor: 84000,
        currency: 'INR',
        note: 'Airbnb utilities split',
        status: 'pending',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];

    transactions = <TransactionRecord>[
      TransactionRecord(
        id: 'tx-1',
        referenceCode: 'FP-8A4C91E2',
        type: 'transfer',
        direction: 'credit',
        status: 'completed',
        amountMinor: 95000,
        feeMinor: 0,
        currency: 'INR',
        category: 'food',
        note: 'Coffee & bakery',
        counterpartyName: 'Ananya Sharma',
        counterpartyHandle: 'ananya',
        createdAt: now.subtract(const Duration(minutes: 42)),
      ),
      TransactionRecord(
        id: 'tx-2',
        referenceCode: 'FP-3D19B7A4',
        type: 'transfer',
        direction: 'debit',
        status: 'completed',
        amountMinor: 150000,
        feeMinor: 0,
        currency: 'INR',
        category: 'health',
        note: 'Gym membership split',
        counterpartyName: 'Maya Nair',
        counterpartyHandle: 'maya',
        createdAt: now.subtract(const Duration(hours: 18)),
      ),
      TransactionRecord(
        id: 'tx-3',
        referenceCode: 'FP-7E22C5D0',
        type: 'card_payment',
        direction: 'debit',
        status: 'completed',
        amountMinor: 164500,
        feeMinor: 0,
        currency: 'INR',
        category: 'bills',
        note: 'Electricity & fiber bill',
        counterpartyName: 'Metro Grid',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      TransactionRecord(
        id: 'tx-4',
        referenceCode: 'FP-1F80A2B9',
        type: 'card_payment',
        direction: 'debit',
        status: 'completed',
        amountMinor: 429900,
        feeMinor: 0,
        currency: 'INR',
        category: 'shopping',
        note: 'Wireless studio headphones',
        counterpartyName: 'AudioTech Store',
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      TransactionRecord(
        id: 'tx-5',
        referenceCode: 'FP-6C47E811',
        type: 'transfer',
        direction: 'credit',
        status: 'completed',
        amountMinor: 350000,
        feeMinor: 0,
        currency: 'INR',
        category: 'travel',
        note: 'Cab & airport share',
        counterpartyName: 'Rohan Verma',
        counterpartyHandle: 'rohan',
        createdAt: now.subtract(const Duration(days: 6)),
      ),
      TransactionRecord(
        id: 'tx-6',
        referenceCode: 'FP-5B90D302',
        type: 'card_payment',
        direction: 'debit',
        status: 'completed',
        amountMinor: 189900,
        feeMinor: 0,
        currency: 'INR',
        category: 'entertainment',
        note: 'Streaming annual bundle',
        counterpartyName: 'StreamFlix',
        createdAt: now.subtract(const Duration(days: 8)),
      ),
      TransactionRecord(
        id: 'tx-7',
        referenceCode: 'FP-9A14F65C',
        type: 'topup',
        direction: 'credit',
        status: 'completed',
        amountMinor: 12500000,
        feeMinor: 0,
        currency: 'INR',
        category: 'salary',
        note: 'Monthly stipend deposit',
        counterpartyName: 'HDFC Bank •••• 3018',
        createdAt: now.subtract(const Duration(days: 14)),
      ),
    ];
  }

  String nextRefCode(String prefix) {
    final rng = Random();
    final hex = List<String>.generate(
      8,
      (_) => rng.nextInt(16).toRadixString(16).toUpperCase(),
    ).join();
    return '$prefix-$hex';
  }

  AnalyticsSummary buildAnalytics(int days) {
    int inflow = 0;
    int outflow = 0;
    final categoryTotals = <String, int>{};
    final categoryCounts = <String, int>{};

    for (final tx in transactions) {
      if (tx.isCredit) {
        inflow += tx.amountMinor;
      } else {
        outflow += tx.amountMinor;
        categoryTotals[tx.category] = (categoryTotals[tx.category] ?? 0) + tx.amountMinor;
        categoryCounts[tx.category] = (categoryCounts[tx.category] ?? 0) + 1;
      }
    }

    final sortedCats = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AnalyticsSummary(
      periodDays: days,
      totalInflowMinor: inflow,
      totalOutflowMinor: outflow,
      savingsRatePct: inflow > 0 ? (((inflow - outflow) / inflow) * 100).round().clamp(0, 100) : 0,
      categories: sortedCats
          .map(
            (e) => CategoryBreakdown(
              category: e.key,
              totalMinor: e.value,
              count: categoryCounts[e.key] ?? 1,
              sharePct: outflow > 0 ? ((e.value / outflow) * 100).round() : 0,
            ),
          )
          .toList(),
      dailySeries: const <DailyFlowPoint>[
        DailyFlowPoint(label: 'Mon', inflowMinor: 1200000, outflowMinor: 320000),
        DailyFlowPoint(label: 'Tue', inflowMinor: 420000, outflowMinor: 189900),
        DailyFlowPoint(label: 'Wed', inflowMinor: 350000, outflowMinor: 429900),
        DailyFlowPoint(label: 'Thu', inflowMinor: 680000, outflowMinor: 164500),
        DailyFlowPoint(label: 'Fri', inflowMinor: 950000, outflowMinor: 245000),
        DailyFlowPoint(label: 'Sat', inflowMinor: 510000, outflowMinor: 310000),
        DailyFlowPoint(label: 'Sun', inflowMinor: 760000, outflowMinor: 150000),
      ],
    );
  }
}
