const admin = require('firebase-admin');
const fs = require('fs');

// Initialize Firebase Admin
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error("Please set GOOGLE_APPLICATION_CREDENTIALS");
  process.exit(1);
}

admin.initializeApp();
const db = admin.firestore();
const auth = admin.auth();

const isDryRun = !process.argv.includes('--apply');

async function main() {
  console.log(`Starting Firebase Audit & Migration... ${isDryRun ? '(DRY RUN)' : '(APPLYING CHANGES)'}`);
  
  const report = {
    timestamp: new Date().toISOString(),
    authUsers: [],
    collections: {},
    usersMissingDoc: [],
    docsMissingAuth: [],
    docsMissingUid: [],
    invalidRoles: [],
    invalidStatuses: [],
    actionsTaken: []
  };

  // 1. Audit Auth Users
  const listUsersResult = await auth.listUsers(1000);
  const authUids = new Set();
  
  for (const user of listUsersResult.users) {
    authUids.add(user.uid);
    report.authUsers.push({
      uid: user.uid,
      email: user.email,
      phone: user.phoneNumber,
      disabled: user.disabled,
      emailVerified: user.emailVerified,
      providerIds: user.providerData.map(p => p.providerId)
    });
  }

  // 2. Audit Users Collection
  const usersSnap = await db.collection('users').get();
  report.collections.users = usersSnap.size;

  const validRoles = ['customer', 'seller', 'rider', 'admin', 'guest'];
  const validStatuses = ['active', 'suspended', 'disabled', 'deleted'];

  for (const doc of usersSnap.docs) {
    const data = doc.data();
    const docId = doc.id;
    let needsUpdate = false;
    const updates = {};

    // Check Auth Match
    if (!authUids.has(docId)) {
      report.docsMissingAuth.push(docId);
    }

    // Check UID
    if (data.uid !== docId) {
      report.docsMissingUid.push({ docId, uid: data.uid });
      updates.uid = docId;
      needsUpdate = true;
    }

    // Check Role
    let role = data.role ? data.role.toLowerCase() : '';
    if (role === 'super_admin') {
      updates.role = 'admin';
      updates.adminPermissions = admin.firestore.FieldValue.arrayUnion('super_admin');
      needsUpdate = true;
      report.invalidRoles.push({ docId, oldRole: data.role, newRole: 'admin' });
    } else if (!validRoles.includes(role)) {
      report.invalidRoles.push({ docId, oldRole: data.role });
    } else if (role !== data.role) {
      updates.role = role; // normalize case
      needsUpdate = true;
    }

    // Check Status
    let status = data.accountStatus ? data.accountStatus.toLowerCase() : '';
    if (!validStatuses.includes(status)) {
      report.invalidStatuses.push({ docId, oldStatus: data.accountStatus });
      updates.accountStatus = 'active'; // Default fix
      needsUpdate = true;
    } else if (status !== data.accountStatus) {
      updates.accountStatus = status;
      needsUpdate = true;
    }

    // Apply updates if needed
    if (needsUpdate) {
      report.actionsTaken.push({ docId, updates });
      if (!isDryRun) {
        await doc.ref.update(updates);
      }
    }
  }

  // Check Auth Users missing docs
  for (const uid of authUids) {
    const docSnap = await db.collection('users').doc(uid).get();
    if (!docSnap.exists) {
      report.usersMissingDoc.push(uid);
    }
  }

  const reportFileName = `audit_report_${Date.now()}.json`;
  fs.writeFileSync(reportFileName, JSON.stringify(report, null, 2));
  console.log(`Audit complete. Report saved to ${reportFileName}`);
}

main().catch(console.error);
