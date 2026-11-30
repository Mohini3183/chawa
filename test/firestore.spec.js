const { readFileSync } = require('fs');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, getDoc } = require('firebase/firestore');

let testEnv;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: "demo-chawa-test",
    firestore: {
      rules: readFileSync('../firestore.rules', 'utf8'),
    },
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

describe("R3-001: Create vs Update Validation", () => {
  it("allows unauthenticated caller to be denied for all private creates", async () => {
    const unauthedDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(setDoc(doc(unauthedDb, 'orders/order1'), { customerId: 'anyone', status: 'placed' }));
  });

  it("allows a valid customer order to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice', { email: 'alice@example.com' }).firestore();
    
    // First setup the user document so isAccountActive() is true
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'orders/order1'), {
      id: 'order1',
      customerId: 'alice',
      shopId: 'shop1',
      sellerId: 'seller1',
      deliveryAddress: {},
      items: [],
      totalAmount: 100,
      paymentMethod: 'cod',
      paymentStatus: 'pending',
      status: 'placed',
      createdAt: 'time',
      updatedAt: 'time',
      statusTimestamps: {},
      stockRestored: false
    }));
  });

  it("rejects an extra undeclared order field", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertFails(setDoc(doc(aliceDb, 'orders/order2'), {
      id: 'order2',
      customerId: 'alice',
      shopId: 'shop1',
      sellerId: 'seller1',
      deliveryAddress: {},
      items: [],
      totalAmount: 100,
      paymentMethod: 'cod',
      paymentStatus: 'pending',
      status: 'placed',
      createdAt: 'time',
      updatedAt: 'time',
      statusTimestamps: {},
      stockRestored: false,
      extraFieldThatIsUndeclared: 'malicious'
    }));
  });

  it("allows a valid conversation to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'conversations/conv1'), {
      participantIds: ['alice', 'bob'],
      status: 'active',
      createdAt: 'time',
      updatedAt: 'time'
    }));
  });

  it("allows a valid first message to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
      await setDoc(doc(context.firestore(), 'conversations/conv1'), { participantIds: ['alice', 'bob'], status: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'conversations/conv1/messages/msg1'), {
      senderId: 'alice',
      text: 'hello',
      createdAt: 'time'
    }));
  });

  it("allows a support ticket to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'supportTickets/ticket1'), {
      customerId: 'alice',
      subject: 'help',
      description: 'issue',
      status: 'open',
      createdAt: 'time',
      updatedAt: 'time'
    }));
  });

  it("allows an account deletion request to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'accountDeletionRequests/alice'), {
      uid: 'alice',
      status: 'pending',
      createdAt: 'time'
    }));
  });

  it("allows a report to be created", async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active' });
    });

    await assertSucceeds(setDoc(doc(aliceDb, 'reports/report1'), {
      reporterId: 'alice',
      targetId: 'prod1',
      targetType: 'product',
      reason: 'spam',
      status: 'open',
      createdAt: 'time',
      updatedAt: 'time'
    }));
  });
});

describe("R3-002: Privilege Escalation", () => {
  it("seller verifier can approve a legitimate seller application", async () => {
    const verifierDb = testEnv.authenticatedContext('verifier1').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/verifier1'), { accountStatus: 'active', adminPermissions: ['seller.verify'] });
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active', role: 'customer' });
    });

    // Update user to seller
    await assertSucceeds(updateDoc(doc(verifierDb, 'users/alice'), {
      role: 'seller',
      verificationStatus: 'approved',
      sellerId: 'alice',
      updatedAt: 'time'
    }));
  });

  it("seller verifier cannot add or remove adminPermissions", async () => {
    const verifierDb = testEnv.authenticatedContext('verifier1').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/verifier1'), { accountStatus: 'active', adminPermissions: ['seller.verify'] });
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active', role: 'customer' });
    });

    // Attempt to grant admin permissions
    await assertFails(updateDoc(doc(verifierDb, 'users/alice'), {
      role: 'seller',
      verificationStatus: 'approved',
      sellerId: 'alice',
      updatedAt: 'time',
      adminPermissions: ['super_admin']
    }));
  });

  it("non-admin user with a forged super_admin string cannot gain access", async () => {
    const attackerDb = testEnv.authenticatedContext('attacker1').firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/attacker1'), { accountStatus: 'active', role: 'customer', adminPermissions: ['super_admin'] });
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active', role: 'customer' });
    });

    // Try to update someone else, which requires super_admin or user.manage
    await assertFails(updateDoc(doc(attackerDb, 'users/alice'), {
      role: 'customer'
    }));
  });

  it("only a true super-admin can modify administrative permissions", async () => {
    const superAdminDb = testEnv.authenticatedContext('admin1', { role: 'super_admin' }).firestore();
    
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/admin1'), { accountStatus: 'active', role: 'super_admin', adminPermissions: ['super_admin'] });
      await setDoc(doc(context.firestore(), 'users/alice'), { accountStatus: 'active', role: 'customer' });
    });

    // True super-admin can update adminPermissions on another user via user.manage rules, wait!
    // isSuperAdmin() returns true. So hasPermission('user.manage') returns true.
    // allow update: if hasPermission('user.manage'). So it succeeds.
    await assertSucceeds(updateDoc(doc(superAdminDb, 'users/alice'), {
      adminPermissions: ['seller.verify']
    }));
  });
});
