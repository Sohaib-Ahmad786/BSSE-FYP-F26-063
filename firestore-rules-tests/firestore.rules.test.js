// D:\toddl-ar\firestore-rules-tests\firestore.rules.test.js
const fs = require('fs');
const path = require('path');
const { before, after, beforeEach, describe, it } = require('node:test');
const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  collection,
  query,
  orderBy,
  getDocs,
} = require('firebase/firestore');

// ---------------------------------------------------------------------------
// Environment bootstrap
// ---------------------------------------------------------------------------

let testEnv;

const PROJECT_ID = 'toddl-ar-42660';
const RULES_PATH = path.resolve(__dirname, '..', 'firestore.rules');

const USER_A = 'user-a';
const USER_B = 'user-b';
const CHILD_A = 'child-a';
const CHILD_B = 'child-b';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function childPath(userId, childId) {
  return `users/${userId}/children/${childId}`;
}

function progressPath(userId, childId, progressId) {
  return `users/${userId}/children/${childId}/progress/${progressId}`;
}

function validChild(overrides = {}) {
  return {
    displayName: 'Test Child',
    ageInYears: 4,
    learningLevel: 'level_2',
    createdAt: '2024-01-01T10:00:00.000Z',
    updatedAt: '2024-01-01T12:00:00.000Z',
    ...overrides,
  };
}

function validProgress(overrides = {}) {
  return {
    childId: CHILD_A,
    activityType: 'alphabet',
    activityId: 'A',
    score: 8,
    maxScore: 10,
    accuracy: 80.0,
    isCompleted: true,
    starsEarned: 2,
    status: 'completed',
    createdAt: '2024-01-01T10:00:00.000Z',
    updatedAt: '2024-01-01T12:00:00.000Z',
    completedAt: '2024-01-01T11:00:00.000Z',
    ...overrides,
  };
}

function progressInProgress(overrides = {}) {
  return {
    childId: CHILD_A,
    activityType: 'counting',
    activityId: 'count-1',
    score: 3,
    maxScore: 10,
    accuracy: 30.0,
    isCompleted: false,
    starsEarned: 1,
    status: 'in_progress',
    createdAt: '2024-01-01T10:00:00.000Z',
    updatedAt: '2024-01-01T12:00:00.000Z',
    ...overrides,
  };
}

async function seedChild(userId, childId, data = validChild()) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), childPath(userId, childId)), data);
  });
}

async function seedProgress(userId, childId, progressId, data = validProgress()) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), progressPath(userId, childId, progressId)),
      data
    );
  });
}

// ---------------------------------------------------------------------------
// Global setup / teardown
// ---------------------------------------------------------------------------

before(async () => {
  const rules = fs.readFileSync(RULES_PATH, 'utf8');
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules,
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

// ---------------------------------------------------------------------------
// 1. Authentication tests
// ---------------------------------------------------------------------------

describe('Authentication', () => {
  it('1. unauthenticated user cannot read a child profile', async () => {
    await seedChild(USER_A, CHILD_A);
    const anon = testEnv.unauthenticatedContext();
    await assertFails(
      getDoc(doc(anon.firestore(), childPath(USER_A, CHILD_A)))
    );
  });

  it('2. unauthenticated user cannot create a child profile', async () => {
    const anon = testEnv.unauthenticatedContext();
    await assertFails(
      setDoc(doc(anon.firestore(), childPath(USER_A, CHILD_A)), validChild())
    );
  });

  it('3. User A cannot read User B\'s child profile', async () => {
    await seedChild(USER_B, CHILD_B);
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      getDoc(doc(alice.firestore(), childPath(USER_B, CHILD_B)))
    );
  });

  it('4. User A cannot read User B\'s progress', async () => {
    await seedChild(USER_B, CHILD_B);
    await seedProgress(USER_B, CHILD_B, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      getDoc(doc(alice.firestore(), progressPath(USER_B, CHILD_B, 'p1')))
    );
  });

  it('5. User A cannot create progress under User B\'s path', async () => {
    await seedChild(USER_B, CHILD_B);
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_B, CHILD_B, 'p1')),
        validProgress({ childId: CHILD_B })
      )
    );
  });
});

// ---------------------------------------------------------------------------
// 6–15. Child profile tests
// ---------------------------------------------------------------------------

describe('Child profiles', () => {
  it('6. valid age 2 / level_1 is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-age2')),
        validChild({ ageInYears: 2, learningLevel: 'level_1' })
      )
    );
  });

  it('7. valid age 3 / level_1 is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-age3')),
        validChild({ ageInYears: 3, learningLevel: 'level_1' })
      )
    );
  });

  it('8. valid age 4 / level_2 is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-age4')),
        validChild({ ageInYears: 4, learningLevel: 'level_2' })
      )
    );
  });

  it('9. valid age 5 / level_3 is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-age5')),
        validChild({ ageInYears: 5, learningLevel: 'level_3' })
      )
    );
  });

  it('10. invalid age is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-bad-age')),
        validChild({ ageInYears: 6 })
      )
    );
  });

  it('11. incorrect learning level is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-bad-level')),
        validChild({ ageInYears: 4, learningLevel: 'level_1' })
      )
    );
  });

  it('12. empty displayName is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-empty-name')),
        validChild({ displayName: '' })
      )
    );
  });

  it('13. displayName longer than 24 characters is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-long-name')),
        validChild({ displayName: 'A'.repeat(25) })
      )
    );
  });

  it('14. unexpected fields are rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), childPath(USER_A, 'c-extra')),
        { ...validChild(), extraField: 'x' }
      )
    );
  });

  it('15. updating createdAt is rejected', async () => {
    await seedChild(USER_A, CHILD_A);
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      updateDoc(doc(alice.firestore(), childPath(USER_A, CHILD_A)), {
        createdAt: '2025-01-01T00:00:00.000Z',
      })
    );
  });
});

// ---------------------------------------------------------------------------
// 16–45. Learning progress tests
// ---------------------------------------------------------------------------

describe('Learning progress', () => {
  beforeEach(async () => {
    await seedChild(USER_A, CHILD_A);
  });

  it('16. valid alphabet progress creation succeeds', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-alphabet')),
        validProgress({ activityType: 'alphabet' })
      )
    );
  });

  it('17. valid letter_tracing progress creation succeeds', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-lt')),
        validProgress({ activityType: 'letter_tracing' })
      )
    );
  });

  it('18. valid counting progress creation succeeds', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-count')),
        validProgress({ activityType: 'counting' })
      )
    );
  });

  it('19. valid ar_learning progress creation succeeds', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-ar')),
        validProgress({ activityType: 'ar_learning' })
      )
    );
  });

  it('20. invalid activity type is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-bad-type')),
        validProgress({ activityType: 'math' })
      )
    );
  });

  it('21. empty activityId is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-empty-aid')),
        validProgress({ activityId: '' })
      )
    );
  });

  it('22. negative score is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-neg-score')),
        validProgress({ score: -1, accuracy: 0.0 })
      )
    );
  });

  it('23. score greater than maxScore is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-score>max')),
        validProgress({ score: 11, maxScore: 10, accuracy: 110.0 })
      )
    );
  });

  it('24. zero maxScore is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-zero-max')),
        validProgress({ maxScore: 0, score: 0, accuracy: 0.0 })
      )
    );
  });

  it('25. incorrect accuracy is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-bad-acc')),
        validProgress({ accuracy: 50.0 }) // actual should be 80.0
      )
    );
  });

  it('26. stars below 0 are rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-neg-stars')),
        validProgress({ starsEarned: -1 })
      )
    );
  });

  it('27. stars above 3 are rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-high-stars')),
        validProgress({ starsEarned: 4 })
      )
    );
  });

  it('28. invalid status is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-bad-status')),
        validProgress({ status: 'paused' })
      )
    );
  });

  it('29. completed progress without completedAt is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    const data = validProgress();
    delete data.completedAt;
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-no-comp')),
        data
      )
    );
  });

  it('30. incomplete progress with completedAt is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-extra-comp')),
        progressInProgress({ completedAt: '2024-01-01T11:00:00.000Z' })
      )
    );
  });

  it('31. completed progress with consistent fields is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-valid-comp')),
        validProgress()
      )
    );
  });

  it('32. incomplete progress with in_progress status is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-valid-inprog')),
        progressInProgress()
      )
    );
  });

  it('33. incomplete progress with failed status is accepted', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-valid-failed')),
        progressInProgress({ status: 'failed' })
      )
    );
  });

  it('34. unexpected fields are rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-extra')),
        { ...validProgress(), extraField: 'x' }
      )
    );
  });

  it('35. wrong childId is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p-wrong-cid')),
        validProgress({ childId: 'other-child' })
      )
    );
  });

  it('36. updating childId is rejected', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      updateDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')), {
        childId: 'other-child',
      })
    );
  });

  it('37. updating createdAt is rejected', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      updateDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')), {
        createdAt: '2025-01-01T00:00:00.000Z',
      })
    );
  });

  it('38. owner can update valid progress fields', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      updateDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')), {
        score: 10,
        accuracy: 100.0,
        updatedAt: '2024-01-01T13:00:00.000Z',
      })
    );
  });

  it('39. owner can read their own progress', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      getDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')))
    );
  });

  it('40. owner can delete their own progress', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      deleteDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')))
    );
  });

  it('41. User A cannot update User B\'s progress', async () => {
    await seedChild(USER_B, CHILD_B);
    await seedProgress(USER_B, CHILD_B, 'p1', validProgress({ childId: CHILD_B }));
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
     updateDoc(doc(alice.firestore(), progressPath(USER_B, CHILD_B, 'p1')), {
       score: 10,
       accuracy: 100.0,
     })
    );
  });

  it('42. User A cannot delete User B\'s progress', async () => {
    await seedChild(USER_B, CHILD_B);
    await seedProgress(USER_B, CHILD_B, 'p1', validProgress({ childId: CHILD_B }));
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      deleteDoc(doc(alice.firestore(), progressPath(USER_B, CHILD_B, 'p1')))
    );
  });

  it('43. progress creation under a nonexistent child profile is rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      setDoc(
        doc(alice.firestore(), progressPath(USER_A, 'ghost-child', 'p1')),
        validProgress({ childId: 'ghost-child' })
      )
    );
  });

  it('44. progress reads under a nonexistent child profile are rejected', async () => {
    const alice = testEnv.authenticatedContext(USER_A);
    await assertFails(
      getDoc(doc(alice.firestore(), progressPath(USER_A, 'ghost-child', 'p1')))
    );
  });

  it('45. owner can delete orphaned progress after its parent child is deleted', async () => {
    await seedProgress(USER_A, CHILD_A, 'p1');
    // Delete the parent child first.
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await deleteDoc(doc(context.firestore(), childPath(USER_A, CHILD_A)));
    });
    // Now the progress is orphaned. Owner must still be able to delete it.
    const alice = testEnv.authenticatedContext(USER_A);
    await assertSucceeds(
      deleteDoc(doc(alice.firestore(), progressPath(USER_A, CHILD_A, 'p1')))
    );
  });
});

// ---------------------------------------------------------------------------
// 46. Query test
// ---------------------------------------------------------------------------

describe('Queries', () => {
  it('46. orderBy updatedAt desc is allowed and returns correct order', async () => {
    await seedChild(USER_A, CHILD_A);
    await seedProgress(USER_A, CHILD_A, 'p-old', {
      ...progressInProgress({ childId: CHILD_A }),
      updatedAt: '2024-01-01T10:00:00.000Z',
    });
    await seedProgress(USER_A, CHILD_A, 'p-mid', {
      ...progressInProgress({ childId: CHILD_A }),
      updatedAt: '2024-01-01T11:00:00.000Z',
    });
    await seedProgress(USER_A, CHILD_A, 'p-new', {
      ...progressInProgress({ childId: CHILD_A }),
      updatedAt: '2024-01-01T12:00:00.000Z',
    });

    const alice = testEnv.authenticatedContext(USER_A);
    const q = query(
      collection(alice.firestore(), `users/${USER_A}/children/${CHILD_A}/progress`),
      orderBy('updatedAt', 'desc')
    );

    const snapshot = await assertSucceeds(getDocs(q));
    const ids = snapshot.docs.map((d) => d.id);
    assert.deepEqual(ids, ['p-new', 'p-mid', 'p-old']);
  });
});