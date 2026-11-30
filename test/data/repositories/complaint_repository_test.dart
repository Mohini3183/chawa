import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chawa/data/repositories/complaint_repository.dart';
import 'package:chawa/data/models/enums/complaint_status.dart';
import 'package:chawa/core/constants/firestore_paths.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late ComplaintRepository complaintRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    complaintRepository = ComplaintRepository(firestore: fakeFirestore);
  });

  group('ComplaintRepository - Tickets & Reports Streaming', () {
    test('streamSupportTickets returns tickets sorted newest first', () async {
      final t1 = DateTime(2026, 10, 20, 10, 0);
      final t2 = DateTime(2026, 10, 22, 12, 0);

      await fakeFirestore.collection(FirestorePaths.supportTickets).doc('ticket_1').set({
        'title': 'Delivery Delayed',
        'description': 'Where is my order?',
        'category': 'Delivery',
        'reportedBy': 'cust_1',
        'target': 'order_1',
        'status': 'open',
        'createdAt': Timestamp.fromDate(t1),
        'updatedAt': Timestamp.fromDate(t1),
      });

      await fakeFirestore.collection(FirestorePaths.supportTickets).doc('ticket_2').set({
        'title': 'Damaged Package',
        'description': 'Screen was cracked upon delivery',
        'category': 'Product',
        'reportedBy': 'cust_2',
        'target': 'order_2',
        'status': 'underReview',
        'createdAt': Timestamp.fromDate(t2),
        'updatedAt': Timestamp.fromDate(t2),
      });

      final tickets = await complaintRepository.streamSupportTickets().first;
      expect(tickets.length, 2);
      expect(tickets[0].id, 'ticket_2'); // Newer first
      expect(tickets[0].sourceType, 'supportTicket');
      expect(tickets[0].status, ComplaintStatus.underReview);
      expect(tickets[1].id, 'ticket_1');
      expect(tickets[1].status, ComplaintStatus.open);
    });

    test('streamReports returns reports with correct sourceType', () async {
      await fakeFirestore.collection(FirestorePaths.reports).doc('rep_1').set({
        'title': 'Counterfeit Item',
        'description': 'Product received is not genuine',
        'category': 'Fraud',
        'reportedBy': 'cust_9',
        'target': 'shop_bad',
        'status': 'open',
        'createdAt': Timestamp.now(),
      });

      final reports = await complaintRepository.streamReports().first;
      expect(reports.length, 1);
      expect(reports.first.sourceType, 'report');
      expect(reports.first.title, 'Counterfeit Item');
    });
  });

  group('ComplaintRepository - Status Transitions & Admin Assignment', () {
    test('updateStatus marks status and records resolvedAt when resolved', () async {
      await fakeFirestore.collection(FirestorePaths.supportTickets).doc('ticket_resolve').set({
        'title': 'Wrong Item',
        'status': 'open',
        'createdAt': Timestamp.now(),
      });

      final updateResult = await complaintRepository.updateStatus(
        id: 'ticket_resolve',
        sourceType: 'supportTicket',
        status: ComplaintStatus.resolved,
      );
      expect(updateResult.isSuccess, isTrue);

      final doc = await fakeFirestore
          .collection(FirestorePaths.supportTickets)
          .doc('ticket_resolve')
          .get();

      expect(doc.data()?['status'], 'resolved');
      expect(doc.data()?['resolvedAt'], isNotNull);
      expect(doc.data()?['updatedAt'], isNotNull);
    });

    test('assignToAdmin assigns admin id to complaint', () async {
      await fakeFirestore.collection(FirestorePaths.reports).doc('rep_assign').set({
        'title': 'Harassment report',
        'status': 'open',
        'createdAt': Timestamp.now(),
      });

      final assignResult = await complaintRepository.assignToAdmin(
        id: 'rep_assign',
        sourceType: 'report',
        adminId: 'admin_master_1',
      );
      expect(assignResult.isSuccess, isTrue);

      final doc = await fakeFirestore
          .collection(FirestorePaths.reports)
          .doc('rep_assign')
          .get();

      expect(doc.data()?['assignedTo'], 'admin_master_1');
      expect(doc.data()?['updatedAt'], isNotNull);
    });
  });
}
